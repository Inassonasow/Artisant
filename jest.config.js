module.exports = {
  testEnvironment: 'jsdom',
  setupFilesAfterEnv: ['<rootDir>/frontend/tests/setup.js'],
  testMatch: [
    '<rootDir>/frontend/**/__tests__/**/*.js',
    '<rootDir>/frontend/**/*.(test|spec).js'
  ],
  collectCoverageFrom: [
    'frontend/**/*.js',
    '!frontend/**/*.min.js',
    '!frontend/node_modules/**',
    '!frontend/dist/**',
    '!frontend/tests/**'
  ],
  coverageDirectory: 'coverage',
  coverageReporters: ['text', 'lcov', 'html'],
  coverageThreshold: {
    global: {
      branches: 80,
      functions: 80,
      lines: 80,
      statements: 80
    }
  },
  moduleNameMapping: {
    '^@/(.*)$': '<rootDir>/frontend/$1'
  },
  transform: {
    '^.+\\.js$': 'babel-jest'
  },
  testPathIgnorePatterns: [
    '/node_modules/',
    '/dist/'
  ],
  verbose: true,
  clearMocks: true,
  restoreMocks: true
};

