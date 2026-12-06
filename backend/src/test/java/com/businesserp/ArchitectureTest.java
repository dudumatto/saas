package com.businesserp;
import org.junit.jupiter.api.Test;
import org.springframework.modulith.core.ApplicationModules;
class ArchitectureTest {
    @Test void moduleBoundariesAreValid() { ApplicationModules.of(BusinessErpApplication.class).verify(); }
}
