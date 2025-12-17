// EduTrack - Main JavaScript File

// ============================================
// Toast Notification System
// ============================================
const Toast = {
    container: null,

    init() {
        this.container = document.getElementById('toastContainer');
        if (!this.container) {
            this.container = document.createElement('div');
            this.container.id = 'toastContainer';
            this.container.className = 'toast-container';
            document.body.appendChild(this.container);
        }
    },

    show(message, type = 'info', duration = 5000) {
        if (!this.container) this.init();

        const toast = document.createElement('div');
        toast.className = `toast toast-${type} animate__animated animate__fadeInRight`;

        const icons = {
            success: 'bi-check-circle-fill',
            error: 'bi-x-circle-fill',
            warning: 'bi-exclamation-triangle-fill',
            info: 'bi-info-circle-fill'
        };

        toast.innerHTML = `
            <div class="toast-icon">
                <i class="bi ${icons[type] || icons.info}"></i>
            </div>
            <div class="toast-content">
                <div class="toast-message">${message}</div>
            </div>
            <button class="toast-close" onclick="Toast.dismiss(this.parentElement)">
                <i class="bi bi-x"></i>
            </button>
            <div class="toast-progress">
                <div class="toast-progress-bar" style="animation-duration: ${duration}ms"></div>
            </div>
        `;

        this.container.appendChild(toast);

        // Auto dismiss
        setTimeout(() => this.dismiss(toast), duration);

        return toast;
    },

    dismiss(toast) {
        if (!toast || !toast.parentElement) return;

        toast.classList.remove('animate__fadeInRight');
        toast.classList.add('animate__fadeOutRight');

        setTimeout(() => {
            if (toast.parentElement) {
                toast.parentElement.removeChild(toast);
            }
        }, 300);
    },

    success(message, duration = 5000) {
        return this.show(message, 'success', duration);
    },

    error(message, duration = 7000) {
        return this.show(message, 'error', duration);
    },

    warning(message, duration = 6000) {
        return this.show(message, 'warning', duration);
    },

    info(message, duration = 5000) {
        return this.show(message, 'info', duration);
    }
};

// ============================================
// Theme Manager
// ============================================
const ThemeManager = {
    currentTheme: 'light',

    init() {
        // Get theme from localStorage or default
        this.currentTheme = localStorage.getItem('edutrack-theme') || 'light';
        this.apply(this.currentTheme);
        this.setupToggle();
    },

    apply(theme) {
        document.documentElement.setAttribute('data-theme', theme);
        this.currentTheme = theme;
        localStorage.setItem('edutrack-theme', theme);

        // Update toggle button appearance
        const toggle = document.getElementById('themeToggle');
        if (toggle) {
            toggle.classList.toggle('dark', theme === 'dark');
        }
    },

    toggle() {
        const newTheme = this.currentTheme === 'light' ? 'dark' : 'light';
        this.apply(newTheme);

        // Optional: Save to server for persistence
        this.saveToServer(newTheme);

        return newTheme;
    },

    setupToggle() {
        const toggle = document.getElementById('themeToggle');
        if (toggle) {
            toggle.addEventListener('click', () => {
                const newTheme = this.toggle();
                Toast.info(`Theme switched to ${newTheme} mode`);
            });
        }
    },

    async saveToServer(theme) {
        try {
            await fetch('/api/settings/theme', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json'
                },
                body: JSON.stringify({ theme })
            });
        } catch (error) {
            console.log('Theme preference saved locally');
        }
    }
};

// ============================================
// Form Validator (Tailwind-style patterns)
// ============================================
const FormValidator = {
    forms: [],

    init() {
        document.querySelectorAll('form[data-validate]').forEach(form => {
            this.setupForm(form);
        });

        // Auto-setup forms with asp-validation
        document.querySelectorAll('form').forEach(form => {
            if (form.querySelector('[asp-validation-for]') || form.querySelector('.field-validation-valid')) {
                this.setupForm(form);
            }
        });
    },

    setupForm(form) {
        if (this.forms.includes(form)) return;
        this.forms.push(form);

        const inputs = form.querySelectorAll('input, select, textarea');

        inputs.forEach(input => {
            // Real-time validation on blur
            input.addEventListener('blur', () => this.validateField(input));

            // Clear error on focus
            input.addEventListener('focus', () => {
                input.classList.remove('is-invalid');
                const feedback = input.parentElement.querySelector('.invalid-feedback');
                if (feedback) feedback.style.display = 'none';
            });

            // Live validation on input
            input.addEventListener('input', () => {
                if (input.classList.contains('is-invalid')) {
                    this.validateField(input);
                }
            });
        });

        // Form submission
        form.addEventListener('submit', (e) => {
            let isValid = true;
            inputs.forEach(input => {
                if (!this.validateField(input)) {
                    isValid = false;
                }
            });

            if (!isValid) {
                e.preventDefault();
                Toast.error('Please fix the errors in the form');

                // Focus first invalid field
                const firstInvalid = form.querySelector('.is-invalid');
                if (firstInvalid) firstInvalid.focus();
            }
        });
    },

    validateField(input) {
        const value = input.value.trim();
        const type = input.type;
        const required = input.hasAttribute('required');
        let isValid = true;
        let message = '';

        // Required check
        if (required && !value) {
            isValid = false;
            message = 'This field is required';
        }

        // Email validation
        else if (type === 'email' && value) {
            const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
            if (!emailRegex.test(value)) {
                isValid = false;
                message = 'Please enter a valid email address';
            }
        }

        // Password validation
        else if (type === 'password' && value && input.hasAttribute('data-validate-password')) {
            if (value.length < 6) {
                isValid = false;
                message = 'Password must be at least 6 characters';
            } else if (!/\d/.test(value)) {
                isValid = false;
                message = 'Password must contain at least one number';
            } else if (!/[a-zA-Z]/.test(value)) {
                isValid = false;
                message = 'Password must contain at least one letter';
            }
        }

        // Confirm password
        else if (input.name === 'ConfirmPassword' || input.id === 'ConfirmPassword') {
            const passwordInput = document.querySelector('input[name="Password"], input[id="Password"]');
            if (passwordInput && value !== passwordInput.value) {
                isValid = false;
                message = 'Passwords do not match';
            }
        }

        // Min length
        else if (input.hasAttribute('minlength')) {
            const minLength = parseInt(input.getAttribute('minlength'));
            if (value.length < minLength) {
                isValid = false;
                message = `Minimum ${minLength} characters required`;
            }
        }

        // Max length
        else if (input.hasAttribute('maxlength')) {
            const maxLength = parseInt(input.getAttribute('maxlength'));
            if (value.length > maxLength) {
                isValid = false;
                message = `Maximum ${maxLength} characters allowed`;
            }
        }

        // Pattern validation
        else if (input.hasAttribute('pattern')) {
            const pattern = new RegExp(input.getAttribute('pattern'));
            if (!pattern.test(value)) {
                isValid = false;
                message = input.getAttribute('data-pattern-message') || 'Invalid format';
            }
        }

        // Apply validation state
        this.setFieldState(input, isValid, message);

        return isValid;
    },

    setFieldState(input, isValid, message) {
        const parent = input.closest('.mb-3') || input.parentElement;

        // Remove existing states
        input.classList.remove('is-valid', 'is-invalid');

        // Find or create feedback element
        let feedback = parent.querySelector('.invalid-feedback');
        if (!feedback) {
            feedback = document.createElement('div');
            feedback.className = 'invalid-feedback';
            input.parentElement.appendChild(feedback);
        }

        if (isValid) {
            input.classList.add('is-valid');
            feedback.style.display = 'none';
        } else {
            input.classList.add('is-invalid');
            feedback.textContent = message;
            feedback.style.display = 'block';
        }
    }
};

// ============================================
// Password Toggle Utility
// ============================================
function togglePassword(btn) {
    const container = btn.closest('.password-toggle');
    const input = container ? container.querySelector('input') : btn.previousElementSibling;
    const icon = btn.querySelector('i');

    if (input.type === 'password') {
        input.type = 'text';
        icon.classList.remove('bi-eye');
        icon.classList.add('bi-eye-slash');
    } else {
        input.type = 'password';
        icon.classList.remove('bi-eye-slash');
        icon.classList.add('bi-eye');
    }
}

// ============================================
// AJAX Form Handling with Toast
// ============================================
const AjaxForm = {
    init() {
        document.querySelectorAll('form[data-ajax="true"]').forEach(form => {
            this.setupForm(form);
        });
    },

    setupForm(form) {
        form.addEventListener('submit', async (e) => {
            e.preventDefault();

            const submitBtn = form.querySelector('button[type="submit"]');
            const originalText = submitBtn.innerHTML;

            // Show loading state
            submitBtn.disabled = true;
            submitBtn.innerHTML = '<span class="spinner-border spinner-border-sm me-2"></span>Processing...';

            try {
                const formData = new FormData(form);
                const response = await fetch(form.action, {
                    method: form.method || 'POST',
                    body: formData
                });

                const result = await response.json();

                if (result.success) {
                    Toast.success(result.message || 'Operation completed successfully');
                    if (result.redirectUrl) {
                        setTimeout(() => window.location.href = result.redirectUrl, 1000);
                    }
                } else {
                    Toast.error(result.message || 'An error occurred');
                }
            } catch (error) {
                Toast.error('A network error occurred. Please try again.');
            } finally {
                submitBtn.disabled = false;
                submitBtn.innerHTML = originalText;
            }
        });
    }
};

// ============================================
// Initialize Everything
// ============================================
document.addEventListener('DOMContentLoaded', () => {
    Toast.init();
    ThemeManager.init();
    FormValidator.init();
    AjaxForm.init();

    // Handle server-side toast messages
    const successMessage = document.querySelector('[data-toast-success]');
    if (successMessage) {
        Toast.success(successMessage.getAttribute('data-toast-success'));
    }

    const errorMessage = document.querySelector('[data-toast-error]');
    if (errorMessage) {
        Toast.error(errorMessage.getAttribute('data-toast-error'));
    }

    // Add smooth scrolling
    document.querySelectorAll('a[href^="#"]').forEach(anchor => {
        anchor.addEventListener('click', function (e) {
            e.preventDefault();
            const target = document.querySelector(this.getAttribute('href'));
            if (target) {
                target.scrollIntoView({ behavior: 'smooth' });
            }
        });
    });

    // Active nav link highlighting
    const currentPath = window.location.pathname;
    document.querySelectorAll('.nav-link').forEach(link => {
        if (link.getAttribute('href') === currentPath) {
            link.classList.add('active');
        }
    });
});

// ============================================
// Utility Functions
// ============================================
const Utils = {
    // Debounce function
    debounce(func, wait) {
        let timeout;
        return function executedFunction(...args) {
            const later = () => {
                clearTimeout(timeout);
                func(...args);
            };
            clearTimeout(timeout);
            timeout = setTimeout(later, wait);
        };
    },

    // Format date
    formatDate(date, format = 'short') {
        const options = format === 'short'
            ? { month: 'short', day: 'numeric', year: 'numeric' }
            : { month: 'long', day: 'numeric', year: 'numeric', hour: '2-digit', minute: '2-digit' };
        return new Date(date).toLocaleDateString('en-US', options);
    },

    // Copy to clipboard
    async copyToClipboard(text) {
        try {
            await navigator.clipboard.writeText(text);
            Toast.success('Copied to clipboard');
        } catch (err) {
            Toast.error('Failed to copy');
        }
    }
};
