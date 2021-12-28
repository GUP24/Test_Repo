CREATE PROCEDURE [stage].[sp_JobLogic_VB_Unum_Fidelity_Payroll_Deduct]
(
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int
)
AS

/******************************************************************
Purpose : This Proc will run job-specific logic for the Unum-Fidelity Payroll Deduct File

Inputs  :	@intClientID
			@intJobID
			@intSystemID
			@intJobRunLogID
			@intTestMode
			@intAuditMode
			@intTrackChanges

Returns :   None

Authors :	Gopala			7/3/2018

History:

Notes:
    
--EXEC DBA.StageToDbo
*******************************************************************/

DECLARE @varMessage VARCHAR(255)
DECLARE @varSPName VARCHAR(100)

DECLARE @varLogMsg  VARCHAR(500)
               
--------------------------------------------------------------------------------------------      
--QC:196010               
Declare @RunDate   DateTime        
DECLARE @vcRegValue   varchar(255)      
--------------------------------------------------------------------------------------------  

DECLARE @dteCurrentDate DATETIME
DECLARE @dtePayrollBeginDate DATETIME
DECLARE @dtePayrollEndDate DATETIME

/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intSystemID int
 DECLARE @intJobRunLogID  int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 50001179
 SET  @intJobID    = 5909
 SET  @intSystemID  = 3
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 1
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/

BEGIN TRY

SET DATEFORMAT MDY

SET @varSPName = 'sp_JobLogic_VB_Unum_Fidelity_Payroll_Deduct'
      
/******************************************************
Create Temp Table 
- For ACCIDENT and HOSPITAL INDEMNITY
- Rest of the products
*******************************************************/
SELECT
                distinct Field3 as SSN,
--		Field7 as LastName,
--		Field8 as FirstName,
		CASE 
			WHEN Field5 in (101,103) THEN 'CRITICAL ILLNESS'
			WHEN Field5 in (111,113) THEN 'ACCIDENT'
			WHEN Field5 in (121,122,125) THEN 'WHOLE LIFE'
			WHEN Field5 in (123) THEN 'UNIVERSAL LIFE'
			WHEN Field5 in (124) THEN 'HOSPITAL INDEMNITY'
		END PlanName,
                Max (Case When Field9 in (1,2,3,7) Then 1 Else 0 End) As EmployeeCoverage,
                Max (Case When Field9 in (2,3,5,8) Then 1 Else 0 End) As SpouseCoverage,
                Max (Case When Field9 in (3,6,7,8) Then 1 Else 0 End) As ChildCoverage,
		cast(0 as money)  as BenefitAmount,
		cast(0 as money)  as DeductionAmount
into #tmpUnum
from DataIOGeneric
where mapjobid = @intJobID 
and mapDirectionFlag = 1
And Field5  in (111,113,124)
Group By Field3, Field5 --Field7, Field8, Field5

insert into #tmpUnum 
SELECT
                Field3 as SSN,
--		Field7 as LastName,
--		Field8 as FirstName,
		CASE 
			WHEN Field5 in (101,103) THEN 'CRITICAL ILLNESS'
			WHEN Field5 in (111,113) THEN 'ACCIDENT'
			WHEN Field5 in (121,122,125) THEN 'WHOLE LIFE'
			WHEN Field5 in (123) THEN 'UNIVERSAL LIFE'
			WHEN Field5 in (124) THEN 'HOSPITAL INDEMNITY'
		END PlanName,
                1 As EmployeeCoverage,
                0 As SpouseCoverage,
                0 As ChildCoverage,
		sum(cast(Field11 as money)) as BenefitAmount,
		sum(cast(Field12 as money)) as DeductionAmount
from DataIOGeneric
where mapjobid = @intJobID  
and mapDirectionFlag = 1
And Field5 not in (111,113,124)
Group By Field3, Field5 --Field7, Field8, Field5

/******************************************************
Insert records from Temp Table into DataIOGeneric
- For ACCIDENT and HOSPITAL INDEMNITY
- Rest of the products
*******************************************************/


INSERT INTO  DataIOGeneric
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 KeyField1,
 Field1,
 --Field2,
 --Field3,
 Field4,
 --Field5,
 Field6
)
SELECT DISTINCT
 @intJobID,				-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,					-- mapDirectionFlag
 1,				-- mapSystemID
 @intClientID,				-- 223675
 'U',					-- mapRecordType
 SSN,					-- KeyField1
 SSN,					-- Field1
 --FirstName,                             -- Field3
 --LastName,                              -- Field2
 PlanName,				-- Field4
 NULL					-- Field6
 /*
 Case
 	When EmployeeCoverage = 1 And SpouseCoverage = 0 And ChildCoverage = 0 Then 1
 	When EmployeeCoverage = 1 And SpouseCoverage = 1 And ChildCoverage = 0 Then 2
 	When EmployeeCoverage = 1 And SpouseCoverage = 1 And ChildCoverage = 1 Then 3
 	When EmployeeCoverage = 0 And SpouseCoverage = 1 And ChildCoverage = 0 Then 5
 	When EmployeeCoverage = 0 And SpouseCoverage = 0 And ChildCoverage = 1 Then 6
 	When EmployeeCoverage = 1 And SpouseCoverage = 0  And ChildCoverage = 1 Then 7
 	When EmployeeCoverage = 0 And SpouseCoverage = 1 And ChildCoverage = 1 Then 8
  End					-- Field6
 */
FROM #tmpUnum
WHERE PlanName IN ('ACCIDENT','HOSPITAL INDEMNITY')

INSERT INTO  DataIOGeneric
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 KeyField1,
 Field1,
 --Field2,
 --Field3,
 Field4,
 Field5,
 Field6
)
SELECT DISTINCT
 @intJobID,				-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,					-- mapDirectionFlag
 1,				-- mapSystemID
 @intClientID,				-- 223675
  'U',					-- mapRecordType
 SSN,					-- KeyField1
 SSN,					-- Field1
 --FirstName,                             -- Field3
 --LastName,                              -- Field2
 PlanName,				-- Field4
 sum(cast(BenefitAmount as money)) as BenefitAmount, 			-- Field5
 NULL					-- Field6
FROM #tmpUnum
WHERE PlanName NOT IN ('ACCIDENT','HOSPITAL INDEMNITY')
Group by SSN, planname --FirstName, LastName, PlanName

/******************************************************
Update Field6 (coverage) 
- For ACCIDENT and HOSPITAL INDEMNITY
- For Records with no employee coverage
*******************************************************/

UPDATE D0 SET D0.Field6 = 
CASE
 	When EmployeeCoverage = 0 And SpouseCoverage = 1 And ChildCoverage = 0 Then 5
 	When EmployeeCoverage = 0 And SpouseCoverage = 0 And ChildCoverage = 1 Then 6
 	When EmployeeCoverage = 0 And SpouseCoverage = 1 And ChildCoverage = 1 Then 8
  End					-- Field6
FROM DataIOGeneric D0
 INNER JOIN #tmpUnum t
 		 ON D0.Field1 = t.SSN
		 AND D0.Field4 = t.PlanName
WHERE D0.mapJobID = @intJobID
AND D0.mapDirectionFlag = 0
and t.planname IN ('ACCIDENT','HOSPITAL INDEMNITY')
and t.EmployeeCoverage = 0


/******************************************************
Update Field6 (coverage) 
- For ACCIDENT and HOSPITAL INDEMNITY
- For Records with employee coverage
*******************************************************/

update D0 set D0.Field6 = 
CASE
 	When EmployeeCoverage = 1 And D0.Field6 = 1 Then 1
 	When EmployeeCoverage = 1 And D0.Field6 = 5 Then 2
 	When EmployeeCoverage = 1 And D0.Field6 = 6 Then 7
 	When EmployeeCoverage = 1 And SpouseCoverage = 1 And ChildCoverage = 1 Then 3
  End					-- Field6
FROM DataIOGeneric D0
 INNER JOIN #tmpUnum t
 		 ON D0.Field1 = t.SSN
		 AND D0.Field4 = t.PlanName
WHERE D0.mapJobID = @intJobID
AND D0.mapDirectionFlag = 0
and t.planname IN ('ACCIDENT','HOSPITAL INDEMNITY')
and t.EmployeeCoverage = 1

/******************************************************
Update Field6 (coverage) 
- For ACCIDENT and HOSPITAL INDEMNITY
- For Records with remaining employee coverage
*******************************************************/

UPDATE D0 SET D0.Field6 = 
CASE
	When EmployeeCoverage = 1 And SpouseCoverage = 0 And ChildCoverage = 0 Then 1
 	When EmployeeCoverage = 1 And SpouseCoverage = 1 And ChildCoverage = 0 Then 2
 	When EmployeeCoverage = 1 And SpouseCoverage = 0 And ChildCoverage = 1 Then 7
 	When EmployeeCoverage = 1 And SpouseCoverage = 1 And ChildCoverage = 1 Then 3
   End					-- Field6
FROM DataIOGeneric D0
 INNER JOIN #tmpUnum t
 		 ON D0.Field1 = t.SSN
		 AND D0.Field4 = t.PlanName
WHERE D0.mapJobID = @intJobID
AND D0.mapDirectionFlag = 0
and t.planname IN ('ACCIDENT','HOSPITAL INDEMNITY')
and D0.Field6 IS NULL


/******************************************************
Update DataIOGeneric (0) with Names from DataIOGeneric (1)
*******************************************************/

/*
UPDATE D0
SET D0.Field2 = D1.field8, D0.field3 = D1.field7
FROM DataIOGeneric D0
 INNER JOIN DataIOGeneric D1
         ON D0.mapJobID = D1.mapJobID
		 AND D0.mapClientID = D1.mapClientID
		 AND D0.field1 = D1.Field3
WHERE D0.mapJobID = @intJobID
AND D0.mapDirectionFlag = 0
*/

UPDATE D0
SET D0.Field2 = (select max(D1.field8) from DataIOGeneric D1 where isnull(D1.field3,'') = isnull(D0.field1,'') and D1.mapdirectionflag = 1 group by D1.field1),
    D0.Field3 = (select max(D1.field7) from DataIOGeneric D1 where isnull(D1.field3,'') = isnull(D0.field1,'') and D1.mapdirectionflag = 1 group by D1.field1)
FROM DataIOGeneric D0
WHERE D0.mapJobID = @intJobID
AND D0.mapDirectionFlag = 0


/******************************************************
Update DataIOGeneric (0) with Standardized names (if client has multiple first names
*******************************************************/

/*
-- Extract only the Employees with mismatched FIRST names
SELECT DISTINCT p.Field1, p.Field2 into #tmpSSNFirst
FROM DataIOGeneric p
WHERE p.mapjobid = @intJobID
AND p.mapDirectionFlag = 0
AND EXISTS (SELECT s.Field1 from DataIOGeneric s WHERE s.mapJobID = @intJobID and s.Field1 = p.Field1 and ISNULL(s.Field2,'') <> ISNULL(p.Field2,''))

-- Standardized First names

UPDATE a
SET Field2 = (select max(s.Field2) from #tmpSSNFirst s where isnull(a.Field1,'') = isnull(s.Field1,'') group by s.Field1) 
FROM #tmpSSNFirst a 


--UPDATE a
--SET a.Field2 = b.Field2
--FROM #tmpSSNFirst a INNER JOIN #tmpSSNFirst b ON a.Field1 = b.Field1 and ISNULL(a.Field2,'') < ISNULL(b.Field2,'')


-- Update output records
UPDATE p SET p.Field2 = t.Field2  
FROM DataIOGeneric p INNER JOIN #tmpSSNFirst t ON p.Field1 = t.Field1
WHERE p.mapJobID = @intJobID
AND p.mapDirectionFlag = 0

-- Extract only the Employees with mismatched LAST names
SELECT DISTINCT p.Field1, p.Field3 into #tmpSSNLast
FROM DataIOGeneric p
WHERE p.mapjobid = @intJobID
AND p.mapDirectionFlag = 0
AND EXISTS (SELECT s.Field1 from DataIOGeneric s WHERE s.mapJobID = @intJobID and s.Field1 = p.Field1 and ISNULL(s.Field3,'') <> ISNULL(p.Field3,''))

-- Standardized Last names

UPDATE a
SET Field3 = (select max(s.Field3) from #tmpSSNLast s where isnull(a.Field1,'') = isnull(s.Field1,'') group by s.Field1) 
FROM #tmpSSNLast a 


--UPDATE a
--SET a.Field3 = b.Field3
--FROM #tmpSSNLast a INNER JOIN #tmpSSNLast b ON a.Field1 = b.Field1 and ISNULL(a.Field3,'') < ISNULL(b.Field3,'')


-- Update output records
UPDATE p SET p.Field3 = t.Field3  
FROM DataIOGeneric p INNER JOIN #tmpSSNLast t ON p.Field1 = t.Field1
WHERE p.mapJobID = @intJobID
AND p.mapDirectionFlag = 0

*/


/******************************************************
Drop temp tables
*******************************************************/

Drop table #tmpUnum
--Drop table #tmpSSNFirst
--Drop table #tmpSSNLast

/******************************************************
Add Heading record
*******************************************************/


 INSERT INTO  DataIOGeneric
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 KeyField1,
 Field1,
 Field2,
 Field3,
 Field4,
 Field5,
 Field6
)
SELECT DISTINCT
 @intJobID,				-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,					-- mapDirectionFlag
 1,				-- mapSystemID
 @intClientID,				-- mapClientID
 'H',					-- mapRecordType
 'H',					-- KeyField1
'SSN', 'First Name', 'Last Name', 'Plan Name', 'Benefit Amount', 'Coverage Level'


END TRY

BEGIN CATCH

   --Get the SP Name from the SysObjects Table
   SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID

   -- Store the Error Message in the var
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   /*************************************************************************
    Log Error and Conclude Job Logging to mapDataProcessorMonitor
   *************************************************************************/
--   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

   RAISERROR(@varMessage, 16, 1)

END CATCH

GO

EXEC DBA.StageToDBO

GO