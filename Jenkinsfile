pipeline {
    agent any

    // Jenkins interroge Git toutes les 2 minutes (GitHub ne peut pas joindre une VM locale)
    triggers { pollSCM('H/2 * * * *') }

    options { disableConcurrentBuilds() }

    environment {
        IMAGE = "localhost:5000/todo-app:${BUILD_NUMBER}"
    }

    stages {
        stage('Tests') {
            steps { sh 'docker build --target test -t todo-app:test app' }
        }
        stage('Construction image') {
            steps { sh 'docker build --target prod -t "$IMAGE" app' }
        }
        stage('Envoi au registre') {
            steps { sh 'docker push "$IMAGE"' }
        }
        stage('Deploiement Kubernetes') {
            steps {
                sh 'sed "s|__IMAGE__|$IMAGE|" k8s/app.yaml | kubectl apply -f -'
                sh 'kubectl -n todo rollout status deployment/todo-app --timeout=180s'
            }
        }
        stage('Verification') {
            steps {
                sh 'curl -fsS --retry 10 --retry-delay 3 --retry-all-errors http://192.168.56.20:30080/health'
            }
        }
    }

    post {
        success { echo "Version ${env.BUILD_NUMBER} déployée : http://192.168.56.20:30080" }
        failure { echo 'Échec : lire le journal ci-dessus, puis vérifier avec kubectl -n todo get pods' }
    }
}
