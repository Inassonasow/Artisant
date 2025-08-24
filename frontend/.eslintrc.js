module.exports = {
  env: {
    browser: true,
    es2021: true,
    node: true,
  },
  extends: [
    'eslint:recommended',
    'prettier'
  ],
  parserOptions: {
    ecmaVersion: 'latest',
    sourceType: 'module',
  },
  rules: {
    // Possible errors
    'no-console': 'warn',
    'no-debugger': 'warn',
    'no-unused-vars': 'warn',
    
    // Best practices
    'eqeqeq': 'error',
    'no-eval': 'error',
    'no-implied-eval': 'error',
    'no-new-func': 'error',
    'no-script-url': 'error',
    'prefer-const': 'error',
    
    // ES6
    'arrow-spacing': 'error',
    'no-var': 'error',
    'object-shorthand': 'error',
    'prefer-arrow-callback': 'error',
    'prefer-template': 'error',
    'template-curly-spacing': 'error',
    
    // Stylistic
    'array-bracket-spacing': ['error', 'never'],
    'block-spacing': 'error',
    'brace-style': ['error', '1tbs'],
    'camelcase': 'warn',
    'comma-dangle': ['error', 'always-multiline'],
    'comma-spacing': 'error',
    'comma-style': 'error',
    'computed-property-spacing': 'error',
    'eol-last': 'error',
    'func-call-spacing': 'error',
    'indent': ['error', 2, { 'SwitchCase': 1 }],
    'key-spacing': 'error',
    'keyword-spacing': 'error',
    'linebreak-style': ['error', 'unix'],
    'max-len': ['warn', { 'code': 100, 'ignoreUrls': true }],
    'new-cap': 'error',
    'new-parens': 'error',
    'no-multiple-empty-lines': ['error', { 'max': 2 }],
    'no-trailing-spaces': 'error',
    'object-curly-spacing': ['error', 'always'],
    'object-property-newline': ['error', { 'allowAllPropertiesOnSameLine': true }],
    'operator-linebreak': ['error', 'before'],
    'padded-blocks': ['error', 'never'],
    'quotes': ['error', 'single', { 'avoidEscape': true }],
    'semi': ['error', 'always'],
    'semi-spacing': 'error',
    'space-before-blocks': 'error',
    'space-before-function-paren': ['error', 'always'],
    'space-in-parens': 'error',
    'space-infix-ops': 'error',
    'space-unary-ops': 'error',
    'spaced-comment': ['error', 'always'],
    
    // Custom rules for this project
    'no-alert': 'warn',
    'no-confusing-arrow': 'error',
    'no-duplicate-imports': 'error',
    'no-useless-constructor': 'error',
    'prefer-destructuring': ['error', {
      'array': false,
      'object': true
    }],
    'sort-imports': ['error', {
      'ignoreCase': false,
      'ignoreDeclarationSort': false,
      'ignoreMemberSort': false,
      'memberSort': ['none', 'all', 'multiple', 'single'],
      'allowSeparatedGroups': true
    }]
  },
  globals: {
    // Browser globals
    'window': 'readonly',
    'document': 'readonly',
    'navigator': 'readonly',
    'console': 'readonly',
    'localStorage': 'readonly',
    'sessionStorage': 'readonly',
    'fetch': 'readonly',
    'Request': 'readonly',
    'Response': 'readonly',
    'Headers': 'readonly',
    'URL': 'readonly',
    'URLSearchParams': 'readonly',
    'FormData': 'readonly',
    'Blob': 'readonly',
    'File': 'readonly',
    'FileReader': 'readonly',
    'Image': 'readonly',
    'Audio': 'readonly',
    'Video': 'readonly',
    'Canvas': 'readonly',
    'WebGLRenderingContext': 'readonly',
    'WebGL2RenderingContext': 'readonly',
    
    // Service Worker globals
    'self': 'readonly',
    'caches': 'readonly',
    'clients': 'readonly',
    'skipWaiting': 'readonly',
    'importScripts': 'readonly',
    
    // PWA globals
    'beforeinstallprompt': 'readonly',
    'appinstalled': 'readonly',
    
    // Custom globals
    'showToast': 'readonly',
    'i18n': 'readonly',
    'pwa': 'readonly'
  },
  overrides: [
    {
      // Service Worker files
      files: ['sw.js'],
      env: {
        serviceworker: true,
        browser: false
      },
      globals: {
        'self': 'readonly',
        'caches': 'readonly',
        'clients': 'readonly',
        'skipWaiting': 'readonly',
        'importScripts': 'readonly'
      }
    },
    {
      // Build files
      files: ['build.js', '.eslintrc.js'],
      env: {
        node: true,
        browser: false
      },
      globals: {
        'require': 'readonly',
        'module': 'readonly',
        'exports': 'readonly',
        '__dirname': 'readonly',
        '__filename': 'readonly',
        'process': 'readonly',
        'Buffer': 'readonly',
        'global': 'readonly'
      }
    }
  ]
};

