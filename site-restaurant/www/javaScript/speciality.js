function nextImage(index) {
    let carousel = document.querySelectorAll('.carousel')[index];
    let images = carousel.querySelectorAll('img');
    let activeIndex = Array.from(images).findIndex(img => img.classList.contains('active'));

    images[activeIndex].classList.remove('active');
    let nextIndex = (activeIndex + 1) % images.length;
    images[nextIndex].classList.add('active');
}

function prevImage(index) {
    let carousel = document.querySelectorAll('.carousel')[index];
    let images = carousel.querySelectorAll('img');
    let activeIndex = Array.from(images).findIndex(img => img.classList.contains('active'));

    images[activeIndex].classList.remove('active');
    let prevIndex = (activeIndex - 1 + images.length) % images.length;
    images[prevIndex].classList.add('active');
}