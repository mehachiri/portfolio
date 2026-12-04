// Sélection des éléments du formulaire
const form = document.querySelector('form');
const inputs = form.querySelectorAll('input');
const submitButton = document.getElementById('submit');

// Messages de validation
const errorMessages = {
    lastname: "❌ Le nom ne peut pas être vide.",
    firstname: "❌ Le prénom ne peut pas être vide.",
    birthdate: "❌ Format de date invalide (jj/mm/aaaa).",
    username: "❌ Le nom d'utilisateur doit contenir au moins 6 caractères.",
    userpwd: "❌ Mot de passe invalide : 12 caractères, majuscule, minuscule, chiffre et spécial.",
    useremail: "❌ Adresse email invalide."
};

// Fonctions de validation
const validations = {
    lastname: value => value.trim() !== '',
    firstname: value => value.trim() !== '',
    birthdate: value => {
        if (!value) return true; // Facultatif
        const regex = /^\d{2}\/\d{2}\/\d{4}$/;
        if (!regex.test(value)) return false;
        const [day, month, year] = value.split('/').map(Number);
        const date = new Date(year, month - 1, day);
        return date.getDate() === day && date.getMonth() === month - 1 && date.getFullYear() === year;
    },
    username: value => value.trim().length >= 6,
    userpwd: value => /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[_\-;:!?./*&$]).{12,}$/.test(value),
    useremail: value => /^[\w.-]+@[\w.-]+\.[a-z]{2,}$/.test(value)
};

// Affichage des erreurs
function showError(input, message) {
    input.classList.add('invalid');
    input.classList.remove('valid');

    let errorSpan = input.nextElementSibling;
    if (!errorSpan || !errorSpan.classList.contains('error-msg')) {
        errorSpan = document.createElement('span');
        errorSpan.className = 'error-msg';
        input.parentNode.insertBefore(errorSpan, input.nextSibling);
    }
    errorSpan.textContent = message;
}

// Masquage des erreurs
function hideError(input) {
    input.classList.remove('invalid');
    input.classList.add('valid');
    const errorSpan = input.nextElementSibling;
    if (errorSpan && errorSpan.classList.contains('error-msg')) {
        errorSpan.remove();
    }
}

// Validation en temps réel
function validateInput(event) {
    const { id, value } = event.target;
    const isValid = validations[id](value);

    isValid ? hideError(event.target) : showError(event.target, errorMessages[id]);
    checkFormValidity();
}

// Validation générale du formulaire
function checkFormValidity() {
    const allValid = Array.from(inputs).every(input => validations[input.id](input.value));
    submitButton.disabled = !allValid;
}

// Validation de formulaire avant soumission
form.addEventListener('submit', function(event) {
    event.preventDefault();

    // Créer un objet FormData à partir du formulaire
    const formData = new FormData(form);

    // Préparer les données pour l'envoi via Fetch
    const data = {};
    formData.forEach((value, key) => {
        data[key] = value;
    });

    // Envoyer les données au serveur via Fetch
    fetch('htbin/register.py', {
        method: 'POST',
        body: new URLSearchParams(data),
    })
    .then(response => response.text())
    .then(responseText => {
        // Afficher la réponse (par exemple, message de succès)
        console.log(responseText);
        alert("✅ Inscription réussie !");
        form.reset();
        inputs.forEach(input => input.classList.remove('valid', 'invalid')); // Réinitialiser les classes
        submitButton.disabled = true;
    })
    .catch(error => {
        console.error('Erreur lors de l\'inscription:', error);
        alert('❌ Une erreur s\'est produite lors de l\'inscription.');
    });
});

// Validation de chaque champ en temps réel
inputs.forEach(input => input.addEventListener('input', validateInput));
