// Fonction pour gérer la soumission du formulaire de commande
function handleOrder(event) {
    event.preventDefault(); // Empêche le rechargement de la page après la soumission du formulaire

    // Récupération des valeurs saisies par l'utilisateur dans le formulaire
    let name = document.getElementById("order_name").value;
    let email = document.getElementById("order_email").value;
    let address = document.getElementById("delivery_address").value;
    let menuItem = document.getElementById("menu_item").options[document.getElementById("menu_item").selectedIndex].text;
    let quantity = document.getElementById("quantity").value;
    let request = document.getElementById("order_request").value.trim() || "Aucune demande spéciale"; // Si le champ est vide, une valeur par défaut est utilisée

    // Création du récapitulatif de commande sous forme de texte HTML
    let summaryText = `
        <strong>Nom :</strong> ${name} <br>
        <strong>Email :</strong> ${email} <br>
        <strong>Adresse de livraison :</strong> ${address} <br>
        <strong>Plat choisi :</strong> ${menuItem} <br>
        <strong>Quantité :</strong> ${quantity} <br>
        <strong>Demande spéciale :</strong> ${request}
    `;

    // Affichage du récapitulatif dans la section correspondante
    document.getElementById("orderSummaryText").innerHTML = summaryText;
    document.getElementById("orderSummary").style.display = "block";

    // Réinitialisation des champs du formulaire après la soumission
    document.getElementById("orderForm").reset();
}

$(document).ready(function() {
    // Animation pour afficher progressivement le nombre d'années d'expérience
    $('.experience-count').each(function () {
        var $this = $(this);
        var countTo = $this.attr('data-count'); // Récupération de la valeur cible
        $({ countNum: $this.text() }).animate({
            countNum: countTo
        },
        {
            duration: 5000, // Durée de l'animation (5 secondes)
            easing: 'swing', // Type d'animation
            step: function () {
                $this.text(Math.floor(this.countNum)); // Mise à jour de la valeur affichée
            },
            complete: function () {
                $this.text(this.countNum); // Assure que la valeur finale est bien affichée
            }
        });
    });

    // Animation similaire pour afficher progressivement le nombre de chefs populaires
    $('.chef-count').each(function () {
        var $this = $(this);
        var countTo = $this.attr('data-count');
        $({ countNum: $this.text() }).animate({
            countNum: countTo
        },
        {
            duration: 5000,
            easing: 'swing',
            step: function () {
                $this.text(Math.floor(this.countNum));
            },
            complete: function () {
                $this.text(this.countNum);
            }
        });
    });
});

// Fonction pour mettre à jour le contenu de la fenêtre modale avec une nouvelle image et un nouveau titre
function updateModal(image, title) {
    document.getElementById('modalImage').src = image; // Changement de l'image affichée dans la modale
    document.getElementById('imageModalLabel').innerText = title; // Mise à jour du titre
    document.getElementById('imageModal').style.display = 'block'; // Affichage de la modale
}

// Fonction pour fermer la fenêtre modale
function closeModal() {
    document.getElementById('imageModal').style.display = 'none'; // Masquer la modale
}

document.addEventListener("DOMContentLoaded", function () {
    // Fonction pour animer les nombres en les incrémentant progressivement
    function animateNumber(element, start, end, duration) {
        if (parseInt(element.textContent) === end) return; // Empêche une réanimation si le nombre est déjà atteint

        let range = end - start; // Calcul de la différence entre le début et la fin
        let current = start; // Valeur initiale
        let increment = 1; // Pas d'incrémentation
        let stepTime = Math.abs(Math.floor(duration / range)); // Calcul de la durée de chaque incrémentation
        
        let timer = setInterval(function () {
            current += increment;
            element.textContent = current; // Mise à jour de l'affichage du nombre
            if (current === end) {
                clearInterval(timer); // Arrête l'animation une fois la valeur finale atteinte
            }
        }, stepTime);
    }

    // Sélection des éléments affichant les nombres animés
    let experienceElement = document.getElementById("experience-number");
    let chefsElement = document.getElementById("chefs-number");

    // Lancer l'animation pour les nombres d'expérience et de chefs
    animateNumber(experienceElement, 1, 15, 5000);  // Expérience : de 1 à 15 en 5s
    animateNumber(chefsElement, 1, 50, 5000);       // Chefs : de 1 à 50 en 5s
});

// Gérer l'activation des onglets
document.addEventListener("DOMContentLoaded", function () {
    const tabButtons = document.querySelectorAll('.tab-button'); // Sélectionne tous les boutons d'onglets
    const tabContents = document.querySelectorAll('.tab-content'); // Sélectionne tous les contenus des onglets

    tabButtons.forEach(button => {
        button.addEventListener('click', function () {
            // Désactiver tous les onglets actifs
            tabButtons.forEach(btn => btn.classList.remove('active'));
            tabContents.forEach(content => content.classList.remove('active'));

            // Activer l'onglet cliqué
            this.classList.add('active');
            document.getElementById(this.getAttribute('data-tab')).classList.add('active');
        });
    });
});

// Détection du défilement pour l'animation d'apparition
document.addEventListener('scroll', function () {
    const fadeInElements = document.querySelectorAll('.fade-in'); // Sélectionne tous les éléments ayant la classe "fade-in"
    
    fadeInElements.forEach(element => {
        if (element.getBoundingClientRect().top < window.innerHeight) {
            element.classList.add('visible'); // Ajoute la classe "visible" lorsque l'élément devient visible à l'écran
        }
    });
});

// Fonction pour afficher l'onglet sélectionné
function showTab(tabId) {
    // Masquer tous les contenus d'onglets
    var tabs = document.querySelectorAll('.tab-pane');
    tabs.forEach(function(tab) {
        tab.classList.remove('active');
    });

    // Afficher le contenu de l'onglet actif
    var activeTab = document.getElementById(tabId);
    activeTab.classList.add('active');

    // Mettre à jour l'apparence des boutons d'onglets
    var links = document.querySelectorAll('.nav-link');
    links.forEach(function(link) {
        link.classList.remove('active');
    });
    document.querySelector(`[onclick="showTab('${tabId}')"]`).classList.add('active');
}

// Fonction pour augmenter le nombre de likes
function increaseLikes(id) {
    let likeElement = document.getElementById("likes-" + id); // Sélectionne l'élément contenant le nombre de likes
    let count = parseInt(likeElement.innerText); // Convertit le texte en nombre
    likeElement.innerText = count + 1; // Incrémente le nombre de likes
}

// Fonction pour gérer l'évaluation par étoiles
function rate(id, stars) {
    let starElements = document.querySelectorAll("#stars-" + id + " span"); // Sélectionne toutes les étoiles du composant
    starElements.forEach((star, index) => {
        if (index < stars) {
            star.classList.add("active"); // Active les étoiles sélectionnées
        } else {
            star.classList.remove("active"); // Désactive les autres étoiles
        }
    });
}

let currentIndex = 0; // L'index de l'avis actuellement affiché dans le carrousel

// Fonction pour changer l'avis affiché dans le carrousel
function moveSlide(step) {
    const slides = document.querySelectorAll('.carousel-item'); // Sélectionne tous les avis dans le carrousel
    const totalSlides = slides.length; // Nombre total d'avis

    // Calcul du nouvel index après déplacement
    currentIndex += step;

    // Si on dépasse la fin, on revient au début
    if (currentIndex < 0) {
        currentIndex = totalSlides - 1;
    } else if (currentIndex >= totalSlides) {
        currentIndex = 0;
    }

    // Déplace le carrousel en fonction du nouvel index
    const carousel = document.querySelector('.carousel');
    carousel.style.transform = `translateX(-${currentIndex * 100}%)`;
}

// Défilement automatique du carrousel toutes les 5 secondes
setInterval(() => {
    moveSlide(1); // Change le slide en avançant d'un élément
}, 5000);  // 5000ms = 5 secondes

// Fonction pour ouvrir la modale "En savoir plus"
function openAboutModal() {
    console.log("Ouverture du modal"); // Aide au débogage
    document.getElementById("enSavoirPlusModal").style.display = "block";
    
}

function closeAboutModal() {
    console.log("Fermeture du modal");
    document.getElementById("enSavoirPlusModal").style.display = "none";
}
// Objet pour stocker les articles du panier
let cart = {};

// Fonction pour mettre à jour la quantité d'un article dans le panier
function updateQuantity(item, change) {
    let itemElement = document.getElementById(`quantity-${item}`); // Sélectionne l'élément contenant la quantité
    let priceElement = itemElement.closest('.item').querySelector('.price'); // Récupère l'élément affichant le prix de l'article
    let price = parseFloat(priceElement.innerText.replace('$', '').trim()); // Convertit le prix en nombre

    // Si l'article n'est pas encore dans le panier, l'initialiser
    if (!cart[item]) {
        cart[item] = { quantity: 0, price: price };
    }

    // Mise à jour de la quantité (empêche d'aller en dessous de 0)
    cart[item].quantity = Math.max(0, cart[item].quantity + change);
    itemElement.innerText = cart[item].quantity; // Mise à jour de l'affichage de la quantité

    updateCart(); // Met à jour l'affichage du panier
}

// Fonction pour mettre à jour l'affichage du panier et calculer le total
function updateCart() {
    let cartList = document.getElementById("cart-items"); // Sélectionne l'élément affichant les articles du panier
    let total = 0; // Initialisation du total du panier
    cartList.innerHTML = ""; // Réinitialisation du contenu de la liste

    // Boucle à travers chaque article du panier
    for (let item in cart) {
        if (cart[item].quantity > 0) {
            let subTotal = cart[item].quantity * cart[item].price; // Calcul du sous-total
            total += subTotal; // Ajout au total général

            // Création d'un élément de liste pour afficher l'article
            let li = document.createElement("li");
            li.innerText = `${item}: ${cart[item].quantity} x $${cart[item].price.toFixed(2)} = $${subTotal.toFixed(2)}`;
            cartList.appendChild(li); // Ajout à la liste des articles du panier
        }
    }

    // Mise à jour de l'affichage du total du panier
    document.getElementById("cart-total").innerText = `$${total.toFixed(2)}`;
    checkPaymentButton(total); // Vérifie si le bouton de paiement doit être affiché
}

// Fonction pour afficher ou masquer le bouton de paiement en fonction du total
function checkPaymentButton(total) {
    let payButton = document.getElementById("pay-button"); // Sélectionne le bouton de paiement
    payButton.style.display = total > 0 ? "block" : "none"; // Affiche le bouton si le total est supérieur à 0
}

// Fonction pour afficher/masquer le panier
function toggleCart() {
    let cartDiv = document.getElementById("cart"); // Sélectionne le div du panier
    cartDiv.classList.toggle("visible"); // Ajoute ou enlève la classe "visible"
}

// Fonction pour fermer le panier
function closeCart() {
    document.getElementById("cart").classList.remove("visible"); // Supprime la classe "visible"
}

// Fonction pour rediriger vers la page de paiement
function redirectToPayment() {
    window.location.href = "page_paiement.html"; // Redirection vers la page de paiement
}

// Lorsque la page se charge, le panier est caché par défaut
window.onload = function() {
    document.getElementById("cart").classList.remove("visible");
};

// Script pour l'animation des compteurs du fichier about.html
$(document).ready(function() {
    // Animation des années d'expérience
    $('.experience-count').each(function () {
        var $this = $(this);
        var countTo = $this.attr('data-count'); // Récupère la valeur finale à atteindre
        $({ countNum: $this.text() }).animate({
            countNum: countTo
        },
        {
            duration: 5000, // Durée de l'animation en millisecondes
            easing: 'swing', // Effet d'animation
            step: function () {
                $this.text(Math.floor(this.countNum)); // Mise à jour du nombre affiché progressivement
            },
            complete: function () {
                $this.text(this.countNum); // Assure que la valeur finale est bien affichée
            }
        });
    });

    // Animation du nombre de chefs populaires
    $('.chef-count').each(function () {
        var $this = $(this);
        var countTo = $this.attr('data-count'); // Récupère la valeur finale à atteindre
        $({ countNum: $this.text() }).animate({
            countNum: countTo
        },
        {
            duration: 5000, // Durée de l'animation en millisecondes
            easing: 'swing', // Effet d'animation
            step: function () {
                $this.text(Math.floor(this.countNum)); // Mise à jour progressive du nombre
            },
            complete: function () {
                $this.text(this.countNum); // Assure que la valeur finale est bien affichée
            }
        });
    });
});

// Fonction pour récupérer les messages
function getMessages() {
    $.ajax({
        url: '/htbin/chatget.py',
        method: 'GET',
        dataType: 'json',
        success: function(data) {
            $('#chatbox').empty();  // Réinitialise la chatbox
            data.forEach(function(msg) {
                var message = `
                    <div class="message">
                        <small>${msg.date} ${msg.time}</small>
                        <strong>${msg.user}</strong>
                        <p>${msg.msg}</p>
                    </div>
                `;
                $('#chatbox').append(message);
            });
            // Scroll automatique vers le bas pour voir le dernier message
            $('#chatbox').scrollTop($('#chatbox')[0].scrollHeight);
        }
    });
}

// Fonction pour envoyer un message
$('#sendBtn').click(function() {
    var msg = $('#msg').val();
    if (!msg) {
        $('#error').text("Le message est requis.");
        return;
    }

    $.ajax({
        url: '/htbin/chatsend.py',
        method: 'POST',
        data: { msg: msg },
        dataType: 'json',
        success: function(response) {
            if (response.num !== 0) {
                $('#error').text(response.msg);  // Affiche l'erreur si présente
            } else {
                $('#error').text('');  // Vide l'erreur en cas de succès
                $('#msg').val('');  // Vide le champ de texte
                getMessages();  // Récupère les messages après l'envoi
            }
        }
    });
});

// Récupérer les messages au chargement de la page
$(document).ready(function() {
    getMessages();
});
// Fonction pour afficher la modale
function openModal(modalId) {
    document.getElementById(modalId).style.display = 'flex';
}

// Fonction pour fermer la modale
function closeModal(modalId) {
    document.getElementById(modalId).style.display = 'none';
}

// Gérer l'ouverture des modales
document.getElementById("privacyBtn").addEventListener("click", function() {
    openModal('privacyModal');
});

document.getElementById("termsBtn").addEventListener("click", function() {
    openModal('termsModal');
});

// Fermer la modale en cliquant à l'extérieur
window.addEventListener("click", function(event) {
    if (event.target.classList.contains('modal')) {
        closeModal('privacyModal');
        closeModal('termsModal');
    }
});
document.getElementById("reservationForm").addEventListener("submit", handleReservation);
document.getElementById("num_people").addEventListener("change", toggleCustomNumberInput);

function handleReservation(event) {
    event.preventDefault(); // Empêche le rechargement

    const formData = new FormData(event.target);
    const firstName = formData.get("first_name");
    const lastName = formData.get("last_name");
    const email = formData.get("email");
    const datetime = formData.get("datetime");
    const numPeople = formData.get("num_people") === "other" ? formData.get("custom_num_people") : formData.get("num_people");
    const specialRequest = formData.get("special_request") || "Aucune";

    // Affichage élégant
    document.getElementById("reservationSummary").style.display = "block";
    document.getElementById("summaryText").innerHTML = `
        <table style="width: 100%; border-collapse: collapse;">
            <tr>
                <th style="padding: 10px; border: 1px solid #ddd;">Prénom</th>
                <td style="padding: 10px; border: 1px solid #ddd;">${firstName}</td>
            </tr>
            <tr>
                <th style="padding: 10px; border: 1px solid #ddd;">Nom</th>
                <td style="padding: 10px; border: 1px solid #ddd;">${lastName}</td>
            </tr>
            <tr>
                <th style="padding: 10px; border: 1px solid #ddd;">Email</th>
                <td style="padding: 10px; border: 1px solid #ddd;">${email}</td>
            </tr>
            <tr>
                <th style="padding: 10px; border: 1px solid #ddd;">Date et Heure</th>
                <td style="padding: 10px; border: 1px solid #ddd;">${new Date(datetime).toLocaleString()}</td>
            </tr>
            <tr>
                <th style="padding: 10px; border: 1px solid #ddd;">Nombre de personnes</th>
                <td style="padding: 10px; border: 1px solid #ddd;">${numPeople}</td>
            </tr>
            <tr>
                <th style="padding: 10px; border: 1px solid #ddd;">Demande spéciale</th>
                <td style="padding: 10px; border: 1px solid #ddd;">${specialRequest}</td>
            </tr>
        </table>
    `;

    // Réinitialiser le formulaire
    event.target.reset();
    toggleCustomNumberInput();
}

// Afficher le champ personnalisé si "Autre..." est sélectionné
function toggleCustomNumberInput() {
    const selectedValue = document.getElementById("num_people").value;
    document.getElementById("customNumPeople").style.display = selectedValue === "other" ? "block" : "none";
}
