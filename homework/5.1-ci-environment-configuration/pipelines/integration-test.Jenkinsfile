pipeline {
    agent any
    stages {
        stage('Docker Test') {
            steps { sh 'docker run --rm hello-world' }
        }
        stage('Build Tools') {
            steps {
                script {
                    def maven = tool 'Maven'
                    def nodejs = tool 'NodeJS'
                    withEnv(["PATH+MAVEN=${maven}/bin", "PATH+NODE=${nodejs}/bin"]) {
                        sh 'java -version && mvn -version && node --version'
                    }
                }
            }
        }
        stage('SonarQube Connectivity') {
            steps {
                withSonarQubeEnv(installationName: 'SonarQube', credentialsId: 'sonarqube-token-backend') {
                    withCredentials([string(credentialsId: 'sonarqube-token-backend', variable: 'SONAR_TOKEN')]) {
                        sh '''#!/bin/sh
                            set -eu
                            curl -fsS -u "$SONAR_TOKEN:" "$SONAR_HOST_URL/api/authentication/validate" | grep -q '"valid":true'
                        '''
                    }
                }
            }
        }
        stage('SonarQube Analysis') {
            steps {
                dir('sonar-smoke') {
                    writeFile file: 'sample.js', text: 'function add(a, b) { return a + b; }\nconsole.log(add(1, 2));\n'
                    withSonarQubeEnv(installationName: 'SonarQube', credentialsId: 'sonarqube-token-backend') {
                        withCredentials([string(credentialsId: 'sonarqube-token-backend', variable: 'SONAR_TOKEN')]) {
                            script {
                                def scanner = tool 'SonarScanner'
                                withEnv(["SCANNER_HOME=${scanner}"]) {
                                    sh '''#!/bin/sh
                                        set -eu
                                        "$SCANNER_HOME/bin/sonar-scanner" -Dsonar.projectKey=mock-ecommerce-backend -Dsonar.sources=. -Dsonar.token="$SONAR_TOKEN"
                                    '''
                                }
                            }
                        }
                    }
                }
            }
        }
        stage('SonarQube Quality Gate') {
            steps {
                timeout(time: 5, unit: 'MINUTES') {
                    waitForQualityGate abortPipeline: true
                }
            }
        }
        stage('Nexus Connectivity') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'nexus-credentials', usernameVariable: 'NEXUS_USER', passwordVariable: 'NEXUS_PASSWORD')]) {
                    sh '''#!/bin/sh
                        set -eu
                        printf 'CI environment integration test: build %s\n' "$BUILD_NUMBER" > integration-test.txt
                        curl -fsS -u "$NEXUS_USER:$NEXUS_PASSWORD" --upload-file integration-test.txt \
                            "http://ci-nexus:8081/repository/raw-snapshots/verification/integration-test.txt"
                        curl -fsS -u "$NEXUS_USER:$NEXUS_PASSWORD" \
                            "http://ci-nexus:8081/repository/raw-snapshots/verification/integration-test.txt" | grep -F "build $BUILD_NUMBER"
                    '''
                }
            }
        }
    }
}
