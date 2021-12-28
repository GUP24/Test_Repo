CREATE PROCEDURE stage.sp_br_TruncateTables  
        (  
        @intEmployersID as int,   
        @intJobsID  as int  
        )  
  
  
AS  
  
-- Modified by RWC on 7/2/2007 to Add Campus and xxx50 tables  
  
-- Modified by RWC on 11/20/2007 to Add CYPersonCoverageCampus, camCYProducts, camCYOptions  
  
-- Modified by RWC on 05/28/2008 to Add xxx66 Tables and DataOutESO  

-- Modified by PK on 08/07/2014 to Add PersonCoverageCampusP01
  
DECLARE @varPreserveArchives as varchar(200)  
  
TRUNCATE TABLE camClasses  
TRUNCATE TABLE camClassesOptions  
TRUNCATE TABLE cameeCoverageLevels  
TRUNCATE TABLE cameeDependentRelation  
TRUNCATE TABLE cameeElectionType  
TRUNCATE TABLE cameeEvents  
TRUNCATE TABLE cameeGender  
TRUNCATE TABLE cameeMaritalStatus  
TRUNCATE TABLE cameePersonStatus  
TRUNCATE TABLE cameeSalutation  
TRUNCATE TABLE camEmployerInfoLabel45  
TRUNCATE TABLE camEmployerOrgDateLabel45  
TRUNCATE TABLE camEmployerOrgLabel45  
TRUNCATE TABLE camEmployers  
TRUNCATE TABLE camEmployers45  
TRUNCATE TABLE camEmployerSalaryLabel45  
TRUNCATE TABLE camEmployersLocation  
TRUNCATE TABLE camEmployersNegativesOptions  
TRUNCATE TABLE camOptions  
TRUNCATE TABLE camOptionsCoverageLevels  
TRUNCATE TABLE camOrgFieldsValues31  
TRUNCATE TABLE camPayCalendar  
TRUNCATE TABLE camPayCycle  
TRUNCATE TABLE camProducts  
TRUNCATE TABLE camProductsCoverageLevels  
TRUNCATE TABLE cameeDependentStatus  
TRUNCATE TABLE camEmployerPersonStatus  
TRUNCATE TABLE camEmployersLocationOptions  
TRUNCATE TABLE camEmployerDependentRelation  
TRUNCATE TABLE camOptionsLevels  
TRUNCATE TABLE camNextYearPayCalendar  
TRUNCATE TABLE camNextYearPayCycle  
TRUNCATE TABLE camState  
-- TD #2370  
TRUNCATE TABLE camCYProducts  
TRUNCATE TABLE camCYOptions  
  
-- Campus Tables  
TRUNCATE TABLE PersonsCampus  
TRUNCATE TABLE PersonCoverageCampus  
TRUNCATE TABLE PersonCoverageCampusP01
TRUNCATE TABLE AppPersonCoverageCampus  
TRUNCATE TABLE PendingPersCoverageCampus  
TRUNCATE TABLE PersonInfoValueCampus  
TRUNCATE TABLE PersonSalaryValueCampus  
TRUNCATE TABLE PersonOrgValueCampus  
TRUNCATE TABLE DependentsCampus  
TRUNCATE TABLE DependentCoverageCampus  
-- TD #2370  
TRUNCATE TABLE CYPersonCoverageCampus  
  
-- xxx50 Tables  
TRUNCATE TABLE Persons50  
TRUNCATE TABLE PersonCoverage50  
TRUNCATE TABLE PersonOrgValue50  
TRUNCATE TABLE PersonInfoValue50  
TRUNCATE TABLE PersonSalaryValue50  
TRUNCATE TABLE PendingPersCoverage50  
TRUNCATE TABLE PersonOrgDateValue50  
TRUNCATE TABLE Dependents50  
TRUNCATE TABLE DependentCoverage50  
TRUNCATE TABLE camOrgFieldsValues31  
  
-- xxx66 Tables  
TRUNCATE TABLE Persons66  
TRUNCATE TABLE PersonCoverage66  
TRUNCATE TABLE Dependents66  
TRUNCATE TABLE DependentCoverage66  
  
-- ESO Table  
TRUNCATE TABLE DataOutESO  
  
  
  
-- DO BAFF  
TRUNCATE TABLE DataOutBAFFEmployees  
TRUNCATE TABLE DataOutBAFFEmployeeCoverage  
TRUNCATE TABLE DataOutBAFFDependents  
TRUNCATE TABLE DataOutBAFFDependentCoverage  
TRUNCATE TABLE DataOutBAFFOrgField  
TRUNCATE TABLE DataOutBAFFSalaryIllustration  
TRUNCATE TABLE DataOutBAFFBeneficiaryCoveragePercents  
TRUNCATE TABLE DataOutBAFFDependentTerminationCoverage  
TRUNCATE TABLE DataOutBAFFEmployeePendingCoverage  
TRUNCATE TABLE DataOutBAFFEmployeeTerminationCoverage  
TRUNCATE TABLE DataOutBAFFTrailer  
TRUNCATE TABLE DataOutBAFFEmployeeTerminationCoverage  
  
-- DO BAFF Single  
TRUNCATE TABLE DataOutSingleBAFFEmployees  
TRUNCATE TABLE DataOutSingleBAFFEmployeeCoverage  
TRUNCATE TABLE DataOutSingleBAFFDependents  
TRUNCATE TABLE DataOutSingleBAFFDependentCoverage  
  
  
-- DO 834  
TRUNCATE TABLE DataOut834INS  
  
TRUNCATE TABLE DataOut834ISA  
TRUNCATE TABLE DataOut834IEA  
TRUNCATE TABLE DataOut834GS  
TRUNCATE TABLE DataOut834GE  
TRUNCATE TABLE DataOut834ST  
TRUNCATE TABLE DataOut834SE  
  
  
TRUNCATE TABLE DataOut834DTP  
TRUNCATE TABLE DataOut834DMG  
TRUNCATE TABLE DataOut834HD  
TRUNCATE TABLE DataOut834REF  
TRUNCATE TABLE DataOut834LX  
TRUNCATE TABLE DataOut834NM1  
TRUNCATE TABLE DataOut834N3  
TRUNCATE TABLE DataOut834N4  
TRUNCATE TABLE DataOut834PER  
TRUNCATE TABLE DataOut834INS  
  
-- DO 834 Archiveexec   
  
exec sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'Preserve834Archive', @varPreserveArchives OUTPUT  
      
  
IF  ISNULL(@varPreserveArchives,0) = 0  
BEGIN  
 TRUNCATE TABLE ArchiveDataOut834INS  
 TRUNCATE TABLE ArchiveDataOut834DTP  
 TRUNCATE TABLE ArchiveDataOut834DMG  
 TRUNCATE TABLE ArchiveDataOut834HD  
 TRUNCATE TABLE ArchiveDataOut834REF  
 TRUNCATE TABLE ArchiveDataOut834LX  
 TRUNCATE TABLE ArchiveDataOut834NM1  
 TRUNCATE TABLE ArchiveDataOut834N3  
 TRUNCATE TABLE ArchiveDataOut834N4  
 TRUNCATE TABLE ArchiveDataOut834PER  
 TRUNCATE TABLE ArchiveDataOut834INS  
END  
  
  
  
go
dba.stagetodbo
go
