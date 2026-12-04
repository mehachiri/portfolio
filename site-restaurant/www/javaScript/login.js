document.addEventListener('DOMContentLoaded', function () {
    const form = document.getElementById('loginForm');
    const messageDiv = document.getElementById('message');

    form.addEventListener('submit', function (event) {
        event.preventDefault(); // Empêche la soumission classique du formulaire

        // Récupérer les valeurs du formulaire
        const username = document.getElementById('username').value;
        const userpwd = document.getElementById('userpwd').value;

        // Création de l'objet XMLHttpRequest
        const xhr = new XMLHttpRequest();
        xhr.open('POST', '/htbin/login.py', true);
        xhr.setRequestHeader('Content-Type', 'application/x-www-form-urlencoded');

        // Créer les données à envoyer (URL encodée)
        const data = `username=${encodeURIComponent(username)}&userpwd=${encodeURIComponent(userpwd)}`;

        // Quand la réponse est reçue
        xhr.onload = function () {
            if (xhr.status === 200) {
                const response = xhr.responseText.trim();
                if (response.startsWith('Bonjour')) {
                    messageDiv.style.color = 'green';
                } else {
                    messageDiv.style.color = 'red';
                }
                messageDiv.textContent = response;
            } else {
                messageDiv.style.color = 'red';
                messageDiv.textContent = 'Erreur de communication avec le serveur.';
            }
        };

        // Envoyer la requête avec les données du formulaire
        xhr.send(data);
    });

    // Permet de soumettre le formulaire avec la touche "Entrée"
    form.addEventListener('keydown', function (event) {
        if (event.key === 'Enter') {
            form.requestSubmit();
        }
    });
});
