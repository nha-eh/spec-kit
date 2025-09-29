# Extended Memory System

The extended memory system provides a structured way to capture and organize project knowledge beyond the core constitution. Unlike the constitution which contains immutable principles, extended memory documents are dynamic, contextual, and selectively loaded.

## Directory Structure

```
extended/
├── architecture/    # Technical decisions, patterns, system design
├── domain/         # Business rules, domain models, terminology  
├── integration/    # External APIs, third-party services, protocols
├── operations/     # Deployment, monitoring, troubleshooting procedures
└── reference/      # Standards, guidelines, checklists, templates
```

## Document Categories

### Architecture
Technical decisions and system design patterns:
- API design patterns and conventions
- Database schema guidelines
- Service boundaries and communication patterns
- Technology stack decisions and rationale

### Domain
Business rules and domain-specific knowledge:
- User workflows and business processes
- Domain models and entity relationships
- Business terminology and definitions
- Regulatory or compliance requirements

### Integration
External system connections and protocols:
- Third-party API integrations
- Webhook configurations
- Data exchange formats
- Authentication and authorization patterns

### Operations
Deployment and operational procedures:
- Monitoring and alerting setup
- Incident response procedures
- Deployment workflows
- Performance optimization guidelines

### Reference
Standards and reference materials:
- Code style guidelines
- Review checklists
- Template libraries
- Best practice collections

## Usage

### Creating Documents
Use the `/docify` command to create new extended memory documents:

```bash
# Interactive creation
/docify "API rate limiting strategy"

# With specific category
/docify "database migration procedures" --category operations

# Update existing document
/docify "update user authentication patterns"
```

### Loading Context
Extended memory documents are loaded on-demand when referenced:

```bash
# Load specific document
"Please reference the API authentication patterns document"

# Load category
"Include the integration documentation context"

# Load multiple documents
"Reference both the deployment procedures and monitoring setup docs"
```

## Document Structure

All extended memory documents follow a consistent template:

- **Overview**: Brief description and purpose
- **Context**: When and why the document is relevant
- **Content**: Main sections with detailed information
- **Related Documents**: Cross-references to other extended docs
- **References**: External sources and standards
- **Metadata**: Category, dates, version, tags

## Best Practices

1. **Specific Titles**: Use descriptive, searchable titles
2. **Clear Context**: Explain when and why to use the document
3. **Cross-Reference**: Link to related documents and external resources
4. **Keep Current**: Update documents when practices change
5. **Tag Appropriately**: Use relevant tags for discoverability

## Integration with Constitution

Extended memory complements the constitution:

- **Constitution**: Immutable principles that govern all development
- **Extended Memory**: Contextual knowledge that supports those principles
- **Relationship**: Extended docs should align with constitutional principles

When conflicts arise, the constitution takes precedence, and extended documents should be updated to maintain alignment.

## Maintenance

Extended memory documents should be:

- **Reviewed regularly** for accuracy and relevance
- **Updated** when practices or systems change
- **Archived** when no longer applicable
- **Cross-referenced** when new related documents are created

The `/docify` command provides tools for maintaining document quality and consistency.
