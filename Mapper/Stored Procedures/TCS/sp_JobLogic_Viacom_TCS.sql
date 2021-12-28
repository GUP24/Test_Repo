CREATE PROCEDURE stage.sp_JobLogic_Viacom_TCS
	(
		@intEmployersID		as int,
		@intJobsID			as int,
		@intLogLoadID		as int,
		@intTestMode		as int,
		@intAuditMode		as int,
		@intTrackChanges	as int
	)

AS Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for Viacom

Returns :   None

Authors :   Jeremy Gannaway  QC#95598 08/31/2010

History:    Jeremy Gannaway     04/18/2011
            -Cleaned up code, removed commented code, etc
            -Added a preceding 0 to some of the DRCs

            Jeremy Gannaway  QC#130175 08/15/2011
            -Added new DRC 0308000
            -Added mapping for Division 0212
            -Modified mapping for PEG 128 and 106

            Sean Dwyer QC#169821 12/18/2012
            -Modified Division Mapping

            Gaye Finn
            Modified DRC/PEG Requiremnents
 
            Sean Macklin QC#185707 22-Nov-2013
            Infile changes 

Notes:

Sample:

DECLARE @intEmployersID  int 
DECLARE @intJobsID   int 
DECLARE @intLogLoadID  int 
DECLARE @intTestMode  int 
DECLARE @intAuditMode int 
DECLARE @intTrackChanges int 
 
SET  @intEmployersID  = 20002 
SET  @intJobsID    = 1401 
SET  @intLogLoadID   = -1 
SET  @intTestMode   = 1 
SET  @intAuditMode = 0 
SET  @intTrackChanges = 0 
 
EXEC  [dbo].[sp_TCS_JobLogic_Viacom_T01]  @intEmployersID, 
            @intJobsID, 
            @intLogLoadID, 
            @intTestMode, 
            @intAuditMode, 
            @intTrackChanges 
*******************************************************************/ 
DECLARE @intError    int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(200) 
 
DECLARE @customerNumber varchar(25) 
DECLARE @customerName varchar(100) 
DECLARE @currentDate datetime 
 
SET NOCOUNT ON 
 
SET @varStoredProc = 'sp_TCS_JobLogic_Viacom_T01' 
SET @customerNumber = '330949214' 
SET @customerName = 'Viacom Inc.' 
SET @currentDate = GetDate() 
 
/***************************************************************************** 
 Build Header 
******************************************************************************/ 
 
DELETE FROM DataOutTCSHeader 
WHERE mapJobsID = @intJobsID 
 
INSERT INTO DataOutTCSHeader 
( 
 mapEmployersID, 
 mapJobsID, 
 mapFileLoadLogID, 
 RecordType, 
 ProcessDateTime, 
 CustomerNumber, 
 CustomerName, 
 EnrollmentType 
) 
VALUES 
( 
 @intEmployersID, 
 @intJobsID, 
 @intLogLoadID, 
 '01', 
 CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000', 
 @customerNumber, 
 @customerName, 
 '1' 
) 
 
 
/***************************************************************************** 
 City PreMapping 
******************************************************************************/ 
 
UPDATE DI 
SET Field14 = Field12 
FROM DataInGeneric DI 
WHERE DI.mapJobsID = @intJobsID 
 AND DI.mapEmployersID = @intEmployersID 
 AND DI.Field14 IS NULL 
 
/***************************************************************************** 
 TCS Mapping - Update Occupation
******************************************************************************/ 
SET @varLogMsg = 'TCS Mapping - Update Occupation' 

	UPDATE D
	SET Occupation = Replace (Convert (VarChar,cast (DI.Field2 As DateTime),101),'/','') + ' ' + D.Occupation
	FROM DataOutTCSDemo D
		INNER JOIN DataInGeneric DI
			ON DI.mapEmployersID = D.mapEmployersID
			AND DI.mapJobsID = D.mapJobsID
			And DI.Field1 = '01'
	WHERE D.mapEmployersID = @intEmployersID
		AND D.mapJobsID = @intJobsID
		AND DI.ErrorFlag IS NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 		 

/***************************************************************************** 
 TCS Mapping - STD Coverage Record Creation 
******************************************************************************/ 
SET @varLogMsg = 'TCS Mapping - STD Coverage Record Creation' 
 
INSERT INTO DataOutTCSCoverage 
( 
 mapEmployersID, 
 mapJobsID, 
 mapFileLoadLogID, 
 RecordType, 
 CustomerNumber, 
 EmployeeID, 
 Product, 
 Policy, 
 Division, 
 PolicyEligibilityGroupClass, 
 Choice, 
 EffectiveDateofEmployeeCoverage, 
 CoverageTerminationDate, 
 Earnings, 
 EarningsPeriod, 
 EmployeePostTaxContribution 
) 
SELECT DISTINCT 
 @intEmployersID,          --mapEmployersID 
 @intJobsID,            --mapJobsID 
 @intLogLoadID,           --mapFileLoadLogID 
 '03',             --RecordType 
 @customerNumber,          --CustomerNumber 
 DI.Field3,            --EmployeeID 
 '0469',             --Product 
 '00221222',            --Policy 
 Field27,             --Division 
 NULL,             --PEG 
 '01',				--Choice 
 CASE             --EffectiveDateofEmployeeCoverage 
  WHEN DateDiff(d, Convert(DateTime,'01/01/2006'), Convert(DateTime,DI.Field20)) > 0 
   THEN DI.Field20 
  ELSE '01/01/2006' 
 END, 
 NULL,             --CoverageTerminationDate 
 REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY, DI.Field28)/100)/52,2)),'.',''),8), ' ', '0'),     --Earnings 
 'WK ',             --EarningsPeriod 
 '000000'            --EmployeePostTaxContribution 
FROM DataInGeneric DI 
WHERE DI.mapEmployersID = @intEmployersID 
 AND DI.mapJobsID = @intJobsID 
 
 AND DI.ErrorFlag IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 TCS Mapping - LTD Coverage Record Creation 
******************************************************************************/ 
SET @varLogMsg = 'TCS Mapping - LTD Coverage Record Creation' 
 
INSERT INTO DataOutTCSCoverage 
( 
 mapEmployersID, 
 mapJobsID, 
 mapFileLoadLogID, 
 RecordType, 
 CustomerNumber, 
 EmployeeID, 
 Product, 
 Policy, 
 Division, 
 PolicyEligibilityGroupClass, 
 Choice, 
 EffectiveDateofEmployeeCoverage, 
 CoverageTerminationDate, 
 Earnings, 
 EarningsPeriod, 
 EmployeePostTaxContribution 
) 
SELECT DISTINCT 
 @intEmployersID,          --mapEmployersID 
 @intJobsID,            --mapJobsID 
 @intLogLoadID,           --mapFileLoadLogID 
 '03',             --RecordType 
 @customerNumber,          --CustomerNumber 
 DI.Field3,            --EmployeeID 
 '0015',             --Product 
 '00221223',            --Policy 
 Field27,   --Division 
 NULL,             --PolicyEligibilityGroupClass 
	Case DI.Field27
		When '0212' Then
  			Case DI.Field33
				When 'E' Then '01'
				When 'EY' Then '02'
			End
		Else
  			Case DI.Field33
				When 'C' Then '01'
				When 'E' Then '02'
				When 'CY' Then '03'
				When 'EY' Then '04'
				Else '01'
			End
	End,             --Choice 
	DI.Field35,	--EffectiveDateofEmployeeCoverage 
 CONVERT(varchar(10),CONVERT(datetime, DI.Field29), 101),--CoverageTerminationDate 
 REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY, DI.Field28)/100)/12,2)),'.',''),8), ' ', '0'),     --Earnings 
 'MO ',             --EarningsPeriod 
   	Case DI.Field33--EmployeePostTaxContribution 
		When 'C' Then '000000'
		When 'E' Then '100000'
		When 'CY' Then '099999'
		When 'EY' Then '100000'
		Else '0000000'
	End 
FROM DataInGeneric DI 
WHERE DI.mapEmployersID = @intEmployersID 
 AND DI.mapJobsID = @intJobsID 
 
 AND DI.ErrorFlag IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 TCS Mapping - DBL (NY) Policy Creation 
******************************************************************************/ 
SET @varLogMsg = 'TCS Mapping - DBL (NY) Policy Creation' 
 
INSERT INTO DataOutTCSCoverage 
( 
 mapEmployersID, 
 mapJobsID, 
 mapFileLoadLogID, 
 RecordType, 
 CustomerNumber, 
 EmployeeID, 
 Product, 
 Policy, 
 Division, 
 PolicyEligibilityGroupClass, 
 Choice, 
 EffectiveDateofEmployeeCoverage, 
 CoverageTerminationDate, 
 Earnings, 
 EarningsPeriod, 
 EmployeePostTaxContribution 
) 
SELECT DISTINCT 
 @intEmployersID,      --mapEmployersID 
 @intJobsID,            --mapJobsID 
 @intLogLoadID,           --mapFileLoadLogID 
 '03',             --RecordType 
 @customerNumber,          --CustomerNumber 
 DI.Field3,            --EmployeeID 
 '0008',             --Product 
 '00221224',            --Policy 
Field27,             --Division 
 '001',             --PolicyEligibilityGroupClass 
 '01',             --Choice 
 CASE             --EffectiveDateofEmployeeCoverage 
  WHEN DateDiff(d, Convert(DateTime,'01/01/2006'), Convert(DateTime,DI.Field20)) > 0 
   THEN DI.Field20 
  ELSE '01/01/2006' 
 END, 
 NULL,--CoverageTerminationDate 
 REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY, DI.Field28)/100)/52,2)),'.',''),8), ' ', '0'),     --Earnings 
 'WK ',  --EarningsPeriod 
 '000000'            --EmployeePostTaxContribution 
FROM DataInGeneric DI 
WHERE DI.mapEmployersID = @intEmployersID 
 AND DI.mapJobsID = @intJobsID 
 AND DI.Field15 = 'NY' 
 AND DI.ErrorFlag IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 TCS Mapping - TDB Policy Mapping 
******************************************************************************/ 
 
SET @varLogMsg = 'TCS Mapping - TDB Policy Creation' 
 
INSERT INTO DataOutTCSCoverage 
( 
 mapEmployersID, 
 mapJobsID, 
 mapFileLoadLogID, 
 RecordType, 
 CustomerNumber, 
 EmployeeID, 
 Product, 
 Policy, 
 Division, 
 PolicyEligibilityGroupClass, 
 Choice, 
 EffectiveDateofEmployeeCoverage, 
 CoverageTerminationDate, 
 Earnings, 
 EarningsPeriod, 
 EmployeePostTaxContribution 
) 
SELECT DISTINCT 
 @intEmployersID,          --mapEmployersID 
 @intJobsID,            --mapJobsID 
 @intLogLoadID,           --mapFileLoadLogID 
 '03',             --RecordType 
 @customerNumber,          --CustomerNumber 
 DI.Field3,            --EmployeeID 
 '0043',             --Product 
 '00221225',            --Policy 
 Field27,             --Division 
 '001',             --PolicyEligibilityGroupClass 
 '01',             --Choice 
 CASE             --EffectiveDateofEmployeeCoverage 
  WHEN DateDiff(d, Convert(DateTime,'01/01/2006'), Convert(DateTime,DI.Field20)) > 0 
   THEN DI.Field20 
  ELSE '01/01/2006' 
 END, 
 NULL,--CoverageTerminationDate 
 REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY, DI.Field28)/100)/52,2)),'.',''),8), ' ', '0'),     --Earnings 
 'WK ',             --EarningsPeriod 
 '000000'            --EmployeePostTaxContribution 
FROM DataInGeneric DI 
WHERE DI.mapEmployersID = @intEmployersID 
 AND DI.mapJobsID = @intJobsID 
 AND DI.Field15 = 'NJ' 
 AND DI.ErrorFlag IS NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 TCS Mapping - PEG and Division Mapping 
******************************************************************************/ 
 
 /***************************************************************************** 
  STD Peg Mapping - 119 
 ******************************************************************************/ 
 SET @varLogMsg = 'STD Peg Mapping - 119' 
 
 UPDATE DOC 
 SET PolicyEligibilityGroupClass = '119' 
 FROM DataOutTCSCoverage DOC 
  INNER JOIN DataInGeneric DI 
   ON DI.mapEmployersID = DOC.mapEmployersID 
   AND DI.mapJobsID = DOC.mapJobsID 
   AND DI.Field3 = DOC.EmployeeID 
 WHERE DOC.mapEmployersID = @intEmployersID 
  AND DOC.mapJobsID = @intJobsID 
  AND DOC.PolicyEligibilityGroupClass IS NULL 
  AND DOC.Policy = '00221222' 
  AND DOC.Product = '0469' 
 
 
AND DI.Field27 IN ('0101','0201','0213') 
AND DI.ErrorFlag IS NULL 
 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 /***************************************************************************** 
  STD Peg Mapping - 120, 121, 122, 123, 124, 125 
 ******************************************************************************/ 
 SET @varLogMsg = 'STD Peg Mapping - 120, 121, 122, 123, 124, 125' 
 
 UPDATE DOC 
 SET PolicyEligibilityGroupClass = CASE 
  WHEN DATEDIFF(dd, CONVERT(varchar,CONVERT(datetime, DI.Field20), 101), @currentDate) >= 3650 THEN '120'  --10 years or more 
  WHEN DATEDIFF(dd, CONVERT(varchar,CONVERT(datetime, DI.Field20), 101), @currentDate) >= 1825 THEN '121' --less than 10 but 5 years or more 
  WHEN DATEDIFF(dd, CONVERT(varchar,CONVERT(datetime, DI.Field20), 101), @currentDate) >= 730  THEN '122' --less than 5 but 2 years or more 
  WHEN DATEDIFF(dd, CONVERT(varchar,CONVERT(datetime, DI.Field20), 101), @currentDate) >= 365  THEN '123' --less than 2 but 1 year or more 
  WHEN DATEDIFF(mm, CONVERT(varchar,CONVERT(datetime, DI.Field20), 101), @currentDate) >= 4    THEN '124' --less than 1 but 4 months or more 
  WHEN DATEDIFF(mm, CONVERT(varchar,CONVERT(datetime, DI.Field20), 101), @currentDate) = 3 THEN 
   CASE 
    WHEN DATENAME (dd, DI.Field20) >  DATENAME (dd, @currentDate) THEN '125' 
    ELSE '124' 
   END 
  ELSE '125' 
 END 
 FROM DataOutTCSCoverage DOC 
  INNER JOIN DataInGeneric DI 
   ON DI.mapEmployersID = DOC.mapEmployersID 
   AND DI.mapJobsID = DOC.mapJobsID 
   AND DI.Field3 = DOC.EmployeeID 
 WHERE DOC.mapEmployersID = @intEmployersID 
  AND DOC.mapJobsID = @intJobsID 
  AND DOC.PolicyEligibilityGroupClass IS NULL 
  AND DOC.Policy = '00221222' 
  AND DOC.Product = '0469' 
  AND DI.Field27 IN ('0301','0306') 
  AND DI.ErrorFlag IS NULL 
 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 /***************************************************************************** 
  STD Peg Mapping - 128 
 ******************************************************************************/ 
 SET @varLogMsg = 'STD Peg Mapping - 128' 
 
 UPDATE DOC 
 SET PolicyEligibilityGroupClass = '128' 
 FROM DataOutTCSCoverage DOC 
  INNER JOIN DataInGeneric DI 
   ON DI.mapEmployersID = DOC.mapEmployersID 
   AND DI.mapJobsID = DOC.mapJobsID 
   AND DI.Field3 = DOC.EmployeeID 
 WHERE DOC.mapEmployersID = @intEmployersID 
  AND DOC.mapJobsID = @intJobsID 
  AND DOC.PolicyEligibilityGroupClass IS NULL 
  AND DOC.Policy = '00221222' 
  AND DOC.Product = '0469' 
  AND DI.Field27 IN ('0212') 
  AND DI.ErrorFlag IS NULL 
 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 /***************************************************************************** 
  STD Peg Mapping - 129 
 ******************************************************************************/ 
 SET @varLogMsg = 'STD Peg Mapping - 129' 
 
 UPDATE DOC 
 SET PolicyEligibilityGroupClass = '129' 
 FROM DataOutTCSCoverage DOC 
  INNER JOIN DataInGeneric DI 
   ON DI.mapEmployersID = DOC.mapEmployersID 
   AND DI.mapJobsID = DOC.mapJobsID 
   AND DI.Field3 = DOC.EmployeeID 
 WHERE DOC.mapEmployersID = @intEmployersID 
  AND DOC.mapJobsID = @intJobsID 
  AND DOC.PolicyEligibilityGroupClass IS NULL 
  AND DOC.Policy = '00221222' 
  AND DOC.Product = '0469' 
  AND DI.Field27 IN ('0401') 
  AND DI.ErrorFlag IS NULL 
 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 /***************************************************************************** 
  STD Peg Mapping - 999 
 ******************************************************************************/ 
 SET @varLogMsg = 'STD Peg Mapping - 999' 
 
 UPDATE DOC 
 SET PolicyEligibilityGroupClass = '999' 
 FROM DataOutTCSCoverage DOC 
  INNER JOIN DataInGeneric DI 
   ON DI.mapEmployersID = DOC.mapEmployersID 
   AND DI.mapJobsID = DOC.mapJobsID 
   AND DI.Field3 = DOC.EmployeeID 
 WHERE DOC.mapEmployersID = @intEmployersID 
  AND DOC.mapJobsID = @intJobsID 
  AND DOC.PolicyEligibilityGroupClass IS NULL 
  AND DOC.Policy = '00221222' 
  AND DOC.Product = '0469' 
  AND DOC.Division = '0999' 
  AND DI.ErrorFlag IS NULL 
 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 /***************************************************************************** 
  LTD Peg Mapping - 001, 002 
 ******************************************************************************/ 
 SET @varLogMsg = 'LTD Peg Mapping - 100, 200' 
 
 UPDATE DOC 
 SET PolicyEligibilityGroupClass = CASE 
  WHEN DOC.Division = '0212' THEN '200' 
  ELSE '100'
 END 
 FROM DataOutTCSCoverage DOC 
  INNER JOIN DataInGeneric DI 
   ON DI.mapEmployersID = DOC.mapEmployersID 
   AND DI.mapJobsID = DOC.mapJobsID 
   AND DI.Field3 = DOC.EmployeeID 
 WHERE DOC.mapEmployersID = @intEmployersID 
  AND DOC.mapJobsID = @intJobsID 
  AND DOC.Policy = '00221223' 
  AND DOC.Product = '0015' 
  AND DI.ErrorFlag IS NULL 
 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Remove NULL records 
******************************************************************************/ 
SET @varLogMsg = 'Remove NULL Records' 
 
DELETE FROM DataOutTCSDemo 
WHERE (CustomerNumber IS NULL) 
 AND( mapJobsID = @intJobsID ) 
 
DELETE FROM DataOutTCSCoverage 
WHERE (CustomerNumber IS NULL) 
 AND( mapJobsID = @intJobsID ) 
 
DELETE FROM DataOutTCSDeduction 
WHERE (CustomerNumber IS NULL) 
 AND( mapJobsID = @intJobsID ) 
 
DELETE FROM DataOutTCSFMLA1 
WHERE (CustomerNumber IS NULL) 
 AND( mapJobsID = @intJobsID ) 
 
DELETE FROM DataOutTCSFMLA2 
WHERE (CustomerNumber IS NULL) 
 AND( mapJobsID = @intJobsID ) 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Build Trailer 
******************************************************************************/ 
 
DELETE FROM DataOutTCSTrailer 
WHERE mapJobsID = @intJobsID 
 
INSERT INTO DataOutTCSTrailer 
( 
 mapEmployersID, 
 mapJobsID, 
 mapFileLoadLogID, 
 RecordType, 
 CustomerNumber 
) 
VALUES 
( 
 @intEmployersID, 
 @intJobsID, 
 @intLogLoadID, 
 '99', 
 @customerNumber 
) 
 
/***************************************************************************** 
 Update Trailer Record Counts 
******************************************************************************/ 
 
SET @varLogMsg = 'Update Trailer Record Counts' 
 
EXEC sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
RETURN 
 
 
ERRORHANDLER: 
 --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 SELECT @varMessage = 
  CASE @intError 
   WHEN 10 THEN 'Error at ' + @varLogMsg 
   ELSE 'General Error at #' + Cast(@intError as varchar) 
  END 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
 /************************************************************************* 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0 
 
 
 RAISERROR(@varMessage, 16, 1) 
 
 RETURN 
 
 End

go
dba.stagetodbo
go
