create procedure stage.sp_CustomJobLogic_CAP_S10
(
@intClientID as int,
@intJobID as int,
@intSystemID as int,
@intJobRunLogID as int,
@intTestMode as int,
@intAuditMode as int,
@intTrackChanges as int
)

As

/******************************************************************
Purpose : Update S10 Fields for Job 2719

Returns : None

Authors : Gaye Finn 12/13/2012

History: Jeremy Gannaway 08/08/2013 QC# 180825
-Modified first query
-Modified mapping of [TerminationDate]

Seamus Cunningham 29/10/2013 QC# 183458
- Do not send any records if the termination date is greater than 60 days prior or after file run date.

Notes:

--EXEC DBA.STAGETODBO
*******************************************************************/

Declare @intError int
Declare @varMessage varchar(255)
Declare @varSPName varchar(50)

Declare @varStoredProc varchar(200)
Declare @varLogMsg varchar(500)
Declare @varDWGroupID varchar(20)
Declare @key varchar(30)
Declare @DetailRecords int
DECLARE @iRowCount INT

/*
DECLARE @intClientID int
DECLARE @intJobID int
DECLARE @intJobRunLogID int
DECLARE @intTestMode int
DECLARE @intAuditMode int
DECLARE @intTrackChanges int

SET @intClientID = 7043
SET @intJobID = 2719
SET @intJobRunLogID = -1
SET @intTestMode = 0
SET @intAuditMode = 0
SET @intTrackChanges = 1
*/

BEGIN TRY

SET @varStoredProc = 'sp_CustomJobLogic_CAP_S10'

SELECT
MC.MemberID,
MC.mapRecordID,
MC.ChoiceAmt1,
MC.BenefitID,
MC.CoverageEndDate,
MC.ElectionTypeCode,
map.BenefitPlanType
INTO #BenefitList
FROM DataIOMemberCoverage MC
INNER JOIN carCAPS10Mapping map
ON map.BenefitID = MC.BenefitID
INNER JOIN DataIOMember ME
ON MC.MemberID = ME.MemberID And MC.mapJobID = ME.mapJobID

WHERE MC.mapJobID =@intJobID
AND MC.mapErrorCode IS NULL
AND MC.ElectionTypeCode NOT IN (54,55)
AND ISNULL(ME.TerminationDate, '01/01/9999') BETWEEN DATEADD(DAY,-60, GETDATE()) AND DATEADD(DAY,60, GETDATE())

-- Do not send any records if the termination date is greater than 60 days prior or after file run date.
-- AND ISNULL(MC.CoverageEndDate, GETDATE()) BETWEEN DATEADD(DAY,-60, GETDATE()) AND DATEADD(DAY,60, GETDATE())
UPDATE DataIOESO
SET
[PolicyNumber]='219378',
[Division]='0001',
[Service]='PCV',
[SSN]=RIGHT('000000000' + REPLACE([MA].[ClientKey],'-',''),9),
[SSNType]='SSN',
[FirstName]=[ME].[NameFirst],
[MiddleInitial]=LEFT([ME].[NameMiddle],1),
[LastName]=[ME].[NameLast],
[HomePhone]=[ME].[HomePhone],
[WorkPhone]=[ME].[WorkPhone],
[StreetAddress1]=[ME].[Address1],
[StreetAddress2]=[ME].[Address2],
[City]=[ME].[City],
[State]=[ME].[State],
[ZipCode]=LEFT([ME].[Zip],5),
[Country]=[ME].[Country],
[Gender]=[ME].[GenderCode],
[BirthDate]=CONVERT(VARCHAR(20),ME.BirthDate,101),
[HireDate]=CONVERT(VARCHAR(20),ME.HireDate,101),
[Salary]=CAST([SA].[SalaryValue] AS DECIMAL(18,0)),
[SalaryMode]='1',
[TerminationDate]= CONVERT(VARCHAR(20),ME.TerminationDate,101),
[EmployeeBasicLIFECoverage]= CAST(MC8.ChoiceAmt1 AS DECIMAL(18,0)) ,
[EmployeeVolLIFECurrentElection]= CAST(MC110.ChoiceAmt1 AS DECIMAL(18,0)),
[EmployeeVolADDCurrentElection]= CAST(MC110.ChoiceAmt1 AS DECIMAL(18,0)),
[SpouseVolLIFECurrentElection]= CAST(ISNULL(MC111.ChoiceAmt1,MC112.ChoiceAmt1) AS DECIMAL(18,0)),
[SpouseVolADDCurrentElection]= CAST(ISNULL(MC111.ChoiceAmt1,MC112.ChoiceAmt1) AS DECIMAL(18,0)),
[ChildVolLIFECurrentElection] =CAST(MC113.ChoiceAmt1 AS DECIMAL(18,0)),
[ChildVolADDCurrentElection]=CAST(MC113.ChoiceAmt1 AS DECIMAL(18,0)),
[Event] =
CASE
/* Employment Termination - "T" */
WHEN
(
(ME.EmploymentStatusCode=0 AND MA.TerminationReason NOT IN (2,4)) OR
ME.EmploymentStatusCode=2 OR
ME.EmploymentStatusCode=3 AND EXISTS (SELECT TOP 1 mapRecordID FROM #BenefitList WHERE BenefitPlanType='EE' AND ElectionTypeCode=27 AND MemberID=ME.MemberID)
)
THEN 'T'
/* Death- "D" */
WHEN
(
ME.EmploymentStatusCode = 0 AND MA.TerminationReason =4
AND EXISTS
(SELECT TOP 1 mapRecordID FROM #BenefitList WHERE BenefitPlanType IN ('SP','CH') AND MemberID=ME.MemberID)
AND EXISTS
(SELECT TOP 1 mapRecordID FROM #BenefitList WHERE BenefitPlanType ='EE' AND MemberID=ME.MemberID)
)
THEN 'D'
ELSE NULL
END

FROM DataIOESO ESO
INNER JOIN DataIOMember ME
ON ESO.MemberID = ME.MemberID AND ME.mapJobID=@intJobID
LEFT JOIN DataIOMemberAdditionalInfo MA
ON ME.MemberID=MA.MemberID AND ME.mapJobID = MA.mapJobID
LEFT JOIN DataIOSalary SA
ON ME.MemberID = SA.MemberID AND ME.mapJobID = SA.mapJobID AND SA.mapErrorCode IS NULL AND SA.SalaryName='annualSalary'
INNER JOIN #BenefitList Ben
ON Ben.MemberID = ESO.MemberID
LEFT JOIN DataIOMemberCoverage MC6
ON MC6.MemberID = ESO.MemberID AND ESO.mapJobID = MC6.mapJobID AND MC6.mapErrorCode IS NULL AND MC6.BenefitID=6
LEFT JOIN DataIOMemberCoverage MC7
ON MC7.MemberID = ESO.MemberID AND ESO.mapJobID = MC7.mapJobID AND MC7.mapErrorCode IS NULL AND MC7.BenefitID=7
LEFT JOIN DataIOMemberCoverage MC8
ON MC8.MemberID = ESO.MemberID AND ESO.mapJobID = MC8.mapJobID AND MC8.mapErrorCode IS NULL AND MC8.BenefitID=8
LEFT JOIN DataIOMemberCoverage MC9
ON MC9.MemberID = ESO.MemberID AND ESO.mapJobID = MC9.mapJobID AND MC9.mapErrorCode IS NULL AND MC9.BenefitID=9
LEFT JOIN DataIOMemberCoverage MC21
ON MC21.MemberID = ESO.MemberID AND ESO.mapJobID = MC21.mapJobID AND MC21.mapErrorCode IS NULL AND MC21.BenefitID=21
LEFT JOIN DataIOMemberCoverage MC22
ON MC22.MemberID = ESO.MemberID AND ESO.mapJobID = MC22.mapJobID AND MC22.mapErrorCode IS NULL AND MC22.BenefitID=22
LEFT JOIN DataIOMemberCoverage MC23
ON MC23.MemberID = ESO.MemberID AND ESO.mapJobID = MC23.mapJobID AND MC23.mapErrorCode IS NULL AND MC23.BenefitID=23
LEFT JOIN DataIOMemberCoverage MC24
ON MC24.MemberID = ESO.MemberID AND ESO.mapJobID = MC24.mapJobID AND MC24.mapErrorCode IS NULL AND MC24.BenefitID=24
LEFT JOIN DataIOMemberCoverage MC106
ON MC106.MemberID = ESO.MemberID AND ESO.mapJobID = MC106.mapJobID AND MC106.mapErrorCode IS NULL AND MC106.BenefitID=106
LEFT JOIN DataIOMemberCoverage MC108
ON MC108.MemberID = ESO.MemberID AND ESO.mapJobID = MC108.mapJobID AND MC108.mapErrorCode IS NULL AND MC108.BenefitID=108
LEFT JOIN DataIOMemberCoverage MC110
ON MC110.MemberID = ESO.MemberID AND ESO.mapJobID = MC110.mapJobID AND MC110.mapErrorCode IS NULL AND MC110.BenefitID=110
LEFT JOIN DataIOMemberCoverage MC111
ON MC111.MemberID = ESO.MemberID AND ESO.mapJobID = MC111.mapJobID AND MC111.mapErrorCode IS NULL AND MC111.BenefitID=111
LEFT JOIN DataIOMemberCoverage MC112
ON MC112.MemberID = ESO.MemberID AND ESO.mapJobID = MC112.mapJobID AND MC112.mapErrorCode IS NULL AND MC112.BenefitID=112
LEFT JOIN DataIOMemberCoverage MC113
ON MC113.MemberID = ESO.MemberID AND ESO.mapJobID = MC113.mapJobID AND MC113.mapErrorCode IS NULL AND MC113.BenefitID=113
LEFT JOIN DataIOMemberCoverage MC119
ON MC119.MemberID = ESO.MemberID AND ESO.mapJobID = MC119.mapJobID AND MC119.mapErrorCode IS NULL AND MC119.BenefitID=119
LEFT JOIN DataIOMemberCoverage MC120
ON MC120.MemberID = ESO.MemberID AND ESO.mapJobID = MC120.mapJobID AND MC120.mapErrorCode IS NULL AND MC120.BenefitID=120

WHERE ESO.mapJobID =@intJobID

--Do not send Employee Benefits for Death Events
UPDATE DataIOESO
SET [EmployeeBasicLIFECoverage] = NULL ,
[EmployeeVolLIFECurrentElection] = NULL,
[EmployeeBasicADDCoverage] = NULL,
[EmployeeVolADDCurrentElection] = NULL
FROM DataIOESO ESO
WHERE ESO.mapJobID =@intJobID
AND ESO.[Event]='D'

END TRY
BEGIN CATCH
--Get the SP Name
Select @varSPName = OBJECT_NAME(@@PROCID)

-- Store the Error Message in the var
SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

--This will Raise the Error with the SP Name :: Error Message Set Above
SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

/*************************************************************************
Log Error and Conclude Job Logging to mapDataProcessorMonitor
*************************************************************************/
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

RAISERROR(@varMessage, 16, 1)
END CATCH

go
dba.stagetodbo
go
