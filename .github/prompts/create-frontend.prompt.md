---
mode: agent
description: Guidelines for developing the EMR frontend web application
applyTo: 'FrontEnd/**'
---

# EMR Frontend Development

## Reference
> 📋 **See**: [project.objective.prompt.md](./project.objective.prompt.md) for overall project context and objectives.

## Purpose
Develop a modern, responsive, and user-friendly web application that enables healthcare providers to efficiently manage patient records, clinical documentation, and administrative tasks while ensuring data security and HIPAA compliance.

## Architecture Principles
1. **Component-Based**: Modular, reusable UI components
2. **Responsive Design**: Mobile-first, works on tablets and desktops
3. **Accessibility**: WCAG 2.1 AA compliance, keyboard navigation
4. **Performance**: Fast load times, optimized rendering
5. **Security**: XSS protection, secure API communication, session management
6. **User Experience**: Intuitive workflows optimized for clinical settings
7. **State Management**: Centralized application state

## Technology Stack Recommendations
- **Framework**: React, Vue.js, or Angular
- **State Management**: Redux/Zustand/Pinia/NgRx
- **Routing**: React Router/Vue Router/Angular Router
- **UI Components**: Material-UI, Ant Design, or custom component library
- **HTTP Client**: Axios/Fetch with interceptors
- **Forms**: React Hook Form/Formik with validation
- **Date Handling**: date-fns or Day.js
- **Build Tool**: Vite or Webpack
- **Testing**: Jest, React Testing Library, Cypress/Playwright

## Application Structure

### Main Modules/Pages

#### 1. Authentication
- Login page with MFA support
- Password reset functionality
- Session timeout warnings
- Secure logout with token cleanup

#### 2. Dashboard
- Quick stats: Today's appointments, pending tasks, alerts
- Recent patients accessed
- System notifications
- Quick actions (new appointment, new patient)

#### 3. Patient Management
- **Patient Search**: Advanced search by name, MRN, DOB, phone
- **Patient List**: Paginated table with sorting and filtering
- **Patient Details**: Comprehensive patient profile with tabs:
  - Demographics & Contact Info
  - Medical History
  - Allergies (with prominent warnings)
  - Vital Signs (graphs and trends)
  - Medications (current and past)
  - Diagnoses
  - Encounters History
  - Documents/Attachments
- **New Patient Registration**: Multi-step form with validation
- **Patient Edit**: Inline editing with audit trail

#### 4. Clinical Encounters
- **Encounter Creation**: Select patient, provider, date/time
- **SOAP Notes**: Structured clinical documentation
  - Subjective: Chief complaint, symptoms
  - Objective: Vital signs, examination findings
  - Assessment: Diagnoses with ICD-10 codes
  - Plan: Treatment plan, prescriptions, follow-up
- **Diagnosis Entry**: ICD-10 code search and autocomplete
- **Procedure Documentation**: CPT codes, notes
- **Clinical Templates**: Specialty-specific note templates

#### 5. Prescription Management
- **New Prescription**: Drug search, dosage, frequency, duration
- **Drug Interaction Checking**: Real-time warnings
- **Allergy Checking**: Automatic alerts for known allergies
- **E-Prescribing**: Electronic prescription transmission
- **Refill Management**: Approve/deny refill requests
- **Medication History**: Patient's complete medication timeline

#### 6. Appointment Scheduling
- **Calendar View**: Day/week/month views
- **Provider Schedules**: Availability management
- **Appointment Booking**: Select patient, provider, time, reason
- **Appointment Reminders**: Email/SMS notifications
- **Waitlist Management**: Track cancellations and openings

#### 7. Reports & Analytics
- **Patient Reports**: Demographics, visit summaries, treatment history
- **Operational Reports**: Appointment statistics, no-show rates
- **Clinical Reports**: Diagnosis trends, prescription patterns
- **Audit Reports**: User activity, PHI access logs
- **Export Functionality**: PDF, CSV, Excel formats

#### 8. Administration
- **User Management**: Create/edit users, assign roles
- **Role & Permission Management**: Configure access controls
- **System Settings**: Configure application parameters
- **Audit Log Viewer**: Search and review system activity

## UI/UX Guidelines

### Design System
- Consistent color scheme (accessible contrast ratios)
- Typography scale for readability
- Icon library for consistent visual language
- Spacing and layout grid system
- Component states (default, hover, active, disabled, error)

### Clinical Workflow Optimization
- **Minimize Clicks**: Common actions accessible within 2-3 clicks
- **Smart Defaults**: Pre-populate forms with likely values
- **Quick Search**: Global search accessible via keyboard shortcut
- **Keyboard Shortcuts**: Power user features for frequent tasks
- **Auto-save**: Prevent data loss with periodic auto-saving
- **Breadcrumbs**: Clear navigation path

### Data Display
- **Tables**: Sortable columns, filterable, exportable
- **Forms**: Inline validation, helpful error messages
- **Date Pickers**: Accessible date selection
- **Graphs**: Vital sign trends, medication timelines
- **Cards**: Summary views for patient info
- **Badges**: Status indicators, alerts, notifications

### Critical Alerts
- **Drug Allergies**: Prominent red warnings before prescribing
- **Drug Interactions**: Warning dialogs with severity levels
- **Abnormal Vitals**: Highlight out-of-range vital signs
- **Mandatory Fields**: Clear indication of required information

## Security Implementation

### Frontend Security
- **XSS Protection**: Sanitize all user inputs and rendered content
- **CSRF Protection**: Implement CSRF tokens for state-changing operations
- **Secure Storage**: Use httpOnly cookies or secure token storage
- **Session Management**: Auto-logout on inactivity, session timeout warnings
- **Input Validation**: Client-side validation (+ server-side validation)
- **Sensitive Data Masking**: Mask SSN, partial credit cards when displaying

### Authentication Flow
1. User enters credentials
2. Backend returns JWT tokens (access + refresh)
3. Store tokens securely (httpOnly cookie or encrypted storage)
4. Include access token in Authorization header for API calls
5. Refresh token before expiration
6. Clear tokens on logout
7. Redirect to login on 401 responses

### Authorization
- Hide/disable UI elements based on user permissions
- Route guards to prevent unauthorized access
- Role-based component rendering
- Always verify permissions on backend (frontend is just UX)

## State Management

### Application State
- **User State**: Current user, roles, permissions
- **Patient Context**: Currently selected patient
- **UI State**: Modal visibility, loading states, notifications
- **Cache**: Reference data (ICD codes, medications, providers)
- **Form State**: Draft notes, unsaved changes

### API Integration
- Centralized API client with interceptors
- Request/response interceptors for auth tokens
- Error handling and retry logic
- Loading state management
- Optimistic updates for better UX
- Cache invalidation strategies

## Performance Optimization
- **Code Splitting**: Lazy load routes and heavy components
- **Memoization**: Prevent unnecessary re-renders
- **Virtual Scrolling**: For large lists (patient search results)
- **Image Optimization**: Compress and lazy load images
- **Bundle Size**: Keep bundles small, analyze and optimize
- **API Call Optimization**: Debounce search inputs, cache static data

## Accessibility Requirements
- **Keyboard Navigation**: All functionality accessible via keyboard
- **Screen Reader Support**: Proper ARIA labels and semantic HTML
- **Focus Management**: Visible focus indicators, logical tab order
- **Color Contrast**: Meet WCAG AA standards (4.5:1 for text)
- **Alt Text**: Descriptive alt text for images
- **Form Labels**: Properly associated labels for all inputs
- **Error Announcements**: Screen reader announcements for errors

## Testing Strategy
1. **Unit Tests**: Test individual components and utilities
2. **Integration Tests**: Test component interactions
3. **E2E Tests**: Test critical user flows (login, create patient, prescribe)
4. **Accessibility Tests**: Automated a11y testing (axe-core)
5. **Visual Regression**: Screenshot comparison for UI consistency
6. **Performance Tests**: Lighthouse scores, bundle size monitoring

## Responsive Design
- **Mobile**: Touch-friendly, essential features only
- **Tablet**: Optimized for clinical carts and bedside use
- **Desktop**: Full feature set, multi-column layouts
- **Breakpoints**: Standard breakpoints (320px, 768px, 1024px, 1440px)

## Error Handling
- User-friendly error messages (avoid technical jargon)
- Toast notifications for transient messages
- Modal dialogs for critical errors
- Inline validation errors on forms
- Graceful degradation when API is unavailable
- Retry mechanisms for failed requests
- Error boundary components to catch React errors

## Code Quality
- TypeScript for type safety (if using React/Vue)
- ESLint and Prettier for code consistency
- Component documentation (prop types, usage examples)
- Meaningful naming conventions
- Reusable utility functions
- Custom hooks for shared logic (React)
- Comments for complex business logic

## Environment Configuration
- Environment variables for API endpoints
- Feature flags for gradual rollouts
- Different configs for dev/staging/production
- Never hardcode sensitive information

## Documentation Requirements
- Component library/Storybook
- Setup and installation guide
- Architecture overview
- Deployment instructions
- User guide for key workflows
- Troubleshooting guide