CREATE procedure [STAGE].[map_DeletePersonWithHistory]  
      	(   
        		@intPersonsID 				int,
        		@intmccEDVEnvironmentID		int,
      			@intRecordsDeleted 			int output,  
      			@intPersonsDeleted 			int output,  
     			@intDeleteTestLocations 	int = 0,
     			@intPrintSQLOnly			int = 0
        )  
  
AS  

/******************************************************************  
Purpose : 	This Proc will delete an Employee from Campus from the specified  
   			mcc EDView Environment  
     
Inputs  :   PersonsID,  
		   	mccEDVEnvironmentID	 
		   	DeleteTestLocations
		   	PrintSQLOnly	
    
Returns :   RecordsDeleted 
			PersonsDeleted
  
Authors : 	Richard W Collins  02/14/2007  ITG #72302  
  
History:   	Richard W Collins  03/28/2008  ITG #77336
			Modifed to include PersonsComment, EmailMessage

			Carlis 7/28/2008
			Eliminate need for link servers    
    
Notes:    
  
Sample:  
  
  
DECLARE @intintPersonsID     as int  
DECLARE @intmccEDVEnvironmentID  as int  
DECLARE @intRecordsDeleted    as int  
DECLARE @intPersonsDeleted    as int  
DECLARE @intDeleteTestLocations  as int  
DECLARE @intPrintSQLOnly    as int  
  
SET @intintPersonsID      = xxxxx  
SET @intDeleteTestLocations   = 0  
SET @intPrintSQLOnly    = 1  
SET @intmccEDVEnvironmentID = 8
  
  
   
EXEC  map_DeletePersonWithHistory   @intintPersonsID,  
           @intmccEDVEnvironmentID,  
          @intRecordsDeleted    OUTPUT,  
          @intPersonsDeleted    OUTPUT,  
          @intDeleteTestLocations,  
          @intPrintSQLOnly  
  
*******************************************************************/  
  
/*  
  
DECLARE @intPersonsID     as int  
DECLARE @intRecordsDeleted    as int  
DECLARE @intPersonsDeleted    as int  
DECLARE @intDeleteTestLocations  as int  
DECLARE @intPrintSQLOnly    as int  
  
  
SET @intPersonsID      = xxxxx  
SET @intDeleteTestLocations   = 0  
SET @intPrintSQLOnly    = 1  
  
*/  
  
    
   
DECLARE @intError   int  
DECLARE @varMessage   varchar(255)  
DECLARE @varSPName   varchar(50)  
  
DECLARE @varSQL    varchar(8000)  
  
DECLARE @varCampusDB   varchar(50)  
DECLARE @varCampusIncDB  varchar(50)  
DECLARE @SQL1    nvarchar(4000)  
DECLARE @paramdef   nvarchar(4000)  
  
  
-- Initialize the counters  
SET @intRecordsDeleted = 0    
SET @intPersonsDeleted = 0   
  
  
-- Get Campus Database Name and Inc Database Name  
SELECT	@varCampusDB = CampusDatabaseName, @varCampusIncDB = IncCampusDatabaseName
FROM	eeDatabaseName

-- Delete logon information    
SET @varSQL = '  
DELETE    
FROM  ' + @varCampusIncDB + '..logon      
WHERE  Logonid in      
(    
 SELECT  LogonID     
 FROM  ' + @varCampusDB + '..Persons     
 WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
)    
'  
  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount   
  
    
-- Delete NextYearSalaries    
SET @varSQL = '  
DELETE NYS    
FROM ' + @varCampusDB + '..NextYearSalaries NYS    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete NextYearSalariesHistory    
SET @varSQL = '  
DELETE NYSH    
FROM ' + @varCampusDB + '..NextYearSalariesHistory NYSH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete NextYearDependentCoverage    
SET @varSQL = '  
DELETE NYDC    
FROM ' + @varCampusDB + '..NextYearDependentCoverage  AS NYDC    
INNER JOIN ' + @varCampusDB + '..Dependents    AS D     
 ON D.DependentsID = NYDC.DependentsID    
WHERE D.PersonsID = ' + CAST(@intPersonsID as varchar) + '   
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete NextYearDependentCoverageHistory   
SET @varSQL = '   
DELETE NYDCH    
FROM ' + @varCampusDB + '..NextYearDependentCoverageHistory  AS NYDCH    
INNER JOIN ' + @varCampusDB + '..Dependents     AS D     
 ON D.DependentsID = NYDCH.DependentsID    
WHERE D.PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete RejectedAppDependentCoverage    
SET @varSQL = '  
DELETE RADC    
FROM ' + @varCampusDB + '..Persons AS P    
INNER JOIN ' + @varCampusDB + '..Dependents     AS D      
 ON D.EmployersID = P.EmployersID    
 AND D.PersonsID = P.PersonsID    
INNER JOIN ' + @varCampusDB + '..RejectedAppDependentCoverage  AS RADC     
 ON RADC.EmployersID = D.EmployersID    
 AND RADC.DependentsID = D.DependentsID    
WHERE P.PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete RejectedAppDependentCoverageHistory    
SET @varSQL = '  
DELETE RADCH    
FROM ' + @varCampusDB + '..Persons AS P    
INNER JOIN ' + @varCampusDB + '..Dependents     AS D       
 ON D.EmployersID = P.EmployersID    
 AND D.PersonsID = P.PersonsID    
INNER JOIN ' + @varCampusDB + '..RejectedAppDependentCoverageHistory  AS RADCH      
 ON RADCH.EmployersID = D.EmployersID    
 AND RADCH.DependentsID = D.DependentsID    
WHERE P.PersonsID = ' + CAST(@intPersonsID as varchar) + '   
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete AppDependentCoverage    
SET @varSQL = '  
DELETE ADC    
FROM ' + @varCampusDB + '..AppDependentCoverage ADC    
INNER JOIN ' + @varCampusDB + '..Dependents  AS D      
 ON D.DependentsID = ADC.DependentsID    
WHERE D.PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete AppDependentCoverageHistory   
SET @varSQL = '   
DELETE ADCH    
FROM ' + @varCampusDB + '..AppDependentCoverageHistory ADCH    
INNER JOIN ' + @varCampusDB + '..Dependents  AS D    
 ON D.DependentsID = ADCH.DependentsID    
WHERE D.PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete DependentCoverage    
SET @varSQL = '  
DELETE DC    
FROM ' + @varCampusDB + '..DependentCoverage DC    
INNER JOIN ' + @varCampusDB + '..Dependents  AS D      
 ON D.DependentsID = DC.DependentsID    
WHERE D.PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete DependentCoverageHistory    
SET @varSQL = '  
DELETE DCH    
FROM ' + @varCampusDB + '..DependentCoverageHistory DCH    
INNER JOIN ' + @varCampusDB + '..Dependents  AS D      
 ON D.DependentsID = DCH.DependentsID    
WHERE D.PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete NextYearBenCvgPer    
SET @varSQL = '  
DELETE NYBCP    
FROM ' + @varCampusDB + '..NextYearBenCvgPer NYBCP    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '   
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete NextYearBenCvgPerHistory   
SET @varSQL = '   
DELETE NYBCPH    
FROM ' + @varCampusDB + '..NextYearBenCvgPerHistory NYBCPH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '   
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete BeneficiaryCoveragePercents   
SET @varSQL = '   
DELETE BCP    
FROM ' + @varCampusDB + '..BeneficiaryCoveragePercents BCP    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete BeneficiaryCoveragePercentsHistory   
SET @varSQL = '   
DELETE BCPH    
FROM ' + @varCampusDB + '..BeneficiaryCoveragePercentsHistory BCPH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete DependentsAdditionalInfo    
SET @varSQL = '  
DELETE DAI    
FROM ' + @varCampusDB + '..Dependents D    
INNER JOIN ' + @varCampusDB + '..DependentsAdditionalInfo AS DAI      
 ON DAI.DependentsID = D.DependentsID    
WHERE D.PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete Dependents   
SET @varSQL = '   
DELETE D    
FROM ' + @varCampusDB + '..Dependents D    
WHERE D.PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete DependentsHistory    
SET @varSQL = '  
DELETE DH    
FROM ' + @varCampusDB + '..DependentsHistory DH    
WHERE DH.PersonsID = ' + CAST(@intPersonsID as varchar) + '   
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete NextYearPersonCoverage     
SET @varSQL = '  
DELETE  NYPC    
FROM ' + @varCampusDB + '..NextYearPersonCoverage AS NYPC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete NextYearPersonCoverageHistory    
SET @varSQL = '  
DELETE  NYPCH    
FROM ' + @varCampusDB + '..NextYearPersonCoverageHistory AS NYPCH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete AppPersonCoverage     
SET @varSQL = '  
DELETE  APC    
FROM ' + @varCampusDB + '..AppPersonCoverage AS APC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '   
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete AppPersonCoverageHistory    
SET @varSQL = '  
DELETE  APCH    
FROM ' + @varCampusDB + '..AppPersonCoverageHistory AS APCH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete NextYearPendingPersCoverage    
SET @varSQL = '  
DELETE NYPPC    
FROM ' + @varCampusDB + '..NextYearPendingPersCoverage AS NYPPC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete NextYearPendingPersCoverageHistory    
SET @varSQL = '  
DELETE NYPPCH    
FROM ' + @varCampusDB + '..NextYearPendingPersCoverageHistory AS NYPPCH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '   
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PendingPersCoverage    
SET @varSQL = '  
DELETE PPC    
FROM  ' + @varCampusDB + '..PendingPersCoverage AS PPC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PendingPersCoverageHistory    
SET @varSQL = '  
DELETE PPCH    
FROM  ' + @varCampusDB + '..PendingPersCoverageHistory AS PPCH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonCoverage    
SET @varSQL = '   
DELETE PC    
FROM  ' + @varCampusDB + '..PersonCoverage AS PC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonCoverageHistory    
SET @varSQL = '  
DELETE PCH    
FROM  ' + @varCampusDB + '..PersonCoverageHistory AS PCH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete EventTracker    
SET @varSQL = '  
DELETE ET    
FROM ' + @varCampusDB + '..EventTracker AS ET    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonDependentCobraCoverage    
SET @varSQL = '  
DELETE PDCC    
FROM ' + @varCampusDB + '..PersonDependentCobraCoverage AS PDCC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonProfileProcessing    
SET @varSQL = '  
DELETE PPP    
FROM ' + @varCampusDB + '..PersonProfileProcessing AS PPP    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete RejectedAppPersonCoverage    
SET @varSQL = '  
DELETE RAPC    
FROM ' + @varCampusDB + '..RejectedAppPersonCoverage AS RAPC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete RejectedAppPersonCoverageHistory    
SET @varSQL = '  
DELETE RAPCH    
FROM ' + @varCampusDB + '..RejectedAppPersonCoverageHistory AS RAPCH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '   
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete RejectedNYPendingPersCoverage    
SET @varSQL = '  
DELETE RNYPPC    
FROM ' + @varCampusDB + '..RejectedNYPendingPersCoverage AS RNYPPC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete RejectedNYPendingPersCoverageHistory    
SET @varSQL = '  
DELETE RNYPPCH    
FROM ' + @varCampusDB + '..RejectedNYPendingPersCoverageHistory AS RNYPPCH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete RejectedPendingPersCoverage  
SET @varSQL = '    
DELETE RPPC    
FROM '+ @varCampusDB + '..RejectedPendingPersCoverage AS RPPC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete RejectedPendingPersCoverageHistory   
SET @varSQL = '   
DELETE RPPCH    
FROM ' + @varCampusDB + '..RejectedPendingPersCoverageHistory AS RPPCH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete RejectedPersonsLevelCoverage    
SET @varSQL = '  
DELETE RPLC    
FROM ' + @varCampusDB + '..RejectedPersonsLevelCoverage AS RPLC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete RejectedPersonsLevelCoverageHistory    
SET @varSQL = '  
DELETE RPLCH    
FROM ' + @varCampusDB + '..RejectedPersonsLevelCoverageHistory AS RPLCH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
  
  
-- Delete AppPersonsLevelCoverage    
SET @varSQL = '  
DELETE APC    
FROM ' + @varCampusDB + '..AppPersonsLevelCoverage AS APC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
-- Delete AppPersonsLevelCoverageHistory  
SET @varSQL = '  
DELETE APC    
FROM ' + @varCampusDB + '..AppPersonsLevelCoverageHistory AS APC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
  
  
-- Delete PersonsLevelCoverage    
SET @varSQL = '  
DELETE PLC    
FROM ' + @varCampusDB + '..PersonsLevelCoverage AS PLC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
-- Delete PersonsLevelCoverageHistory  
SET @varSQL = '  
DELETE PLC    
FROM ' + @varCampusDB + '..PersonsLevelCoverageHistory AS PLC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
  
  
  
-- Delete PremiumPayment    
SET @varSQL = '  
DELETE PLC    
FROM ' + @varCampusDB + '..PremiumPayment AS PLC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
-- Delete PremiumPaymentHistory  
SET @varSQL = '  
DELETE PLC    
FROM ' + @varCampusDB + '..PremiumPaymentHistory AS PLC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
  
-- Delete PremiumAllocation    
SET @varSQL = '  
DELETE PLC    
FROM ' + @varCampusDB + '..PremiumAllocation AS PLC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
-- Delete PremiumAllocationHistory  
SET @varSQL = '  
DELETE PLC    
FROM ' + @varCampusDB + '..PremiumAllocationHistory AS PLC    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
  
  
-- Delete DependentCOBCoverage   
SET @varSQL = '   
DELETE COB    
FROM ' + @varCampusDB + '..DependentCOBCoverage AS COB    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete DependentCOBCoverageHistory    
SET @varSQL = '  
DELETE COBH    
FROM ' + @varCampusDB + '..DependentCOBCoverageHistory AS COBH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonCOBCoverage    
SET @varSQL = '  
DELETE COB    
FROM ' + @varCampusDB + '..PersonCOBCoverage AS COB    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '   
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonCOBCoverageHistory    
SET @varSQL = '  
DELETE COBH    
FROM ' + @varCampusDB + '..PersonCOBCoverageHistory AS COBH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete Cost Processing Table    
SET @varSQL = '  
DELETE CP    
FROM ' + @varCampusDB + '..CostProcessing CP    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonInfoValue    
SET @varSQL = '  
DELETE IV    
FROM ' + @varCampusDB + '..PersonInfoValue AS IV    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '   
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonInfoValueHistory    
SET @varSQL = '  
DELETE IVH    
FROM ' + @varCampusDB + '..PersonInfoValueHistory AS IVH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '   
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonOrgDateValue    
SET @varSQL = '  
DELETE ODV    
FROM ' + @varCampusDB + '..PersonOrgDateValue AS ODV    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonOrgDateValueHistory    
SET @varSQL = '  
DELETE ODVH    
FROM ' + @varCampusDB + '..PersonOrgDateValueHistory AS ODVH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonOrgValue    
SET @varSQL = '  
DELETE OV    
FROM ' + @varCampusDB + '..PersonOrgValue AS OV    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonOrgValueHistory  
SET @varSQL = '    
DELETE OVH    
FROM ' + @varCampusDB + '..PersonOrgValueHistory AS OVH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonSalaryIllustration    
SET @varSQL = '  
DELETE SI    
FROM ' + @varCampusDB + '..PersonSalaryIllustration AS SI    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonSalaryIllustrationHistory    
SET @varSQL = '  
DELETE SIH    
FROM ' + @varCampusDB + '..PersonSalaryIllustrationHistory AS SIH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonSalaryValue    
SET @varSQL = '  
DELETE SV    
FROM ' + @varCampusDB + '..PersonSalaryValue AS SV    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '   
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
   
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonSalaryValueHistory    
SET @varSQL = '  
DELETE SVH    
FROM ' + @varCampusDB + '..PersonSalaryValueHistory AS SVH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    

-- Delete EmailRequests   
SET @varSQL = '   
DELETE ER    
FROM ' + @varCampusDB + '..EmailRequests AS ER    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete EmailRequestsHistory    
SET @varSQL = '  
DELETE ERH    
FROM ' + @varCampusDB + '..EmailRequestsHistory AS ERH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonAdditionalInfo    
SET @varSQL = '  
DELETE PAI    
FROM ' + @varCampusDB + '..PersonAdditionalInfo AS PAI    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
-- Delete PersonAdditionalInfoHistory    
SET @varSQL = '  
DELETE PAIH    
FROM ' + @varCampusDB + '..PersonAdditionalInfoHistory AS PAIH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    


--ITG #77336

--EmailCustomMessage
SET @varSQL = '
DELETE ECM  
FROM  EmailCustomMessage ECM
		INNER JOIN EmailRequests ER
			ON ER.EmailRequestID = ECM.EmailRequestID
WHERE ER.PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)

set @intRecordsDeleted = @intRecordsDeleted + @@rowcount  


--EmailRequests
SET @varSQL = '
DELETE ER  
FROM  EmailRequests ER
WHERE ER.PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)

  

-- Delete PersonsComment
SET @varSQL = '
DELETE PC  
FROM  PersonsComment AS PC  
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + ' 
'


IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)

set @intRecordsDeleted = @intRecordsDeleted + @@rowcount  
  
  
-- Delete PersonsCommentHistory  
SET @varSQL = '
DELETE PCH  
FROM  PersonsCommentHistory AS PCH  
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + ' 
'

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)

set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    

--End ITG #77336

    
-- Delete Persons    
SET @varSQL = '  
DELETE P    
FROM ' + @varCampusDB + '..Persons AS P    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intPersonsDeleted = @@rowcount    
set @intRecordsDeleted = @intRecordsDeleted + @intPersonsDeleted    
    
    
-- Delete PersonsHistory    
SET @varSQL = '  
DELETE PH    
FROM ' + @varCampusDB + '..PersonsHistory AS PH    
WHERE PersonsID = ' + CAST(@intPersonsID as varchar) + '    
'  
IF(@intPrintSQLOnly = 1)  
 PRINT (@varSQL)  
ELSE  
 EXEC(@varSQL)  
  
set @intRecordsDeleted = @intRecordsDeleted + @@rowcount    
    
    
    
    
    
IF @@ERROR != 0    
 BEGIN    
 SET  @intError = 1    
 GOTO ERRORHANDLER    
 END    
    
    
RETURN 1    
    
    
ERRORHANDLER:    
 --Get the SP Name from the SysObjects Table    
 SELECT @varSPName = Name    
 FROM SysObjects    
 WHERE ID = @@PROCID    
    
 -- Store the Error Message in the var    
 SELECT @varMessage =     
  CASE @intError    
   WHEN 1 THEN 'Error - '    
   END    
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
 RAISERROR(@varMessage, 16, 1)    
    
 RETURN -1    
    
  
  
SET NOCOUNT OFF  

