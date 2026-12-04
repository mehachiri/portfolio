$(document).ready(function() {
    // Fonction d'animation des compteurs
    function animateCounters() {
        // Animation des années d'expérience
        $('.experience-count').each(function () {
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

        // Animation du nombre de chefs populaires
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
    }

    // Lancer les animations dès le chargement de la page
    animateCounters();

    // Ouvrir la modale
    $('#openModalBtn').click(function() {
        $('#enSavoirPlusModal').fadeIn();
    });

    // Fermer la modale
    $('#closeModalBtn').click(function() {
        $('#enSavoirPlusModal').fadeOut();
    });

    // Fermer la modale si on clique en dehors du contenu
    $(window).click(function(event) {
        if ($(event.target).is('#enSavoirPlusModal')) {
            $('#enSavoirPlusModal').fadeOut();
        }
    });
});