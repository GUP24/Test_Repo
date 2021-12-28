Create Procedure stage.sp_JobLogic_NYLife_STDFML
      (
       @intClientID    as int,
       @intJobID      as int,
       @intSystemID  as int,
       @intJobRunLogID  as int,
       @intTestMode    as int,
       @intAuditMode    as int,
       @intTrackChanges as int
      )

As

/******************************************************************
Purpose :
This Procedure will run job specific logic for the New York Life STD/FML Feed

Inputs : ClientID
   JobID
   TestMode
   AuditMode
   TrackChanges

Returns : None

Authors : G Finn 23/Jan/2013

History:


Notes:

*******************************************************************/


Declare @intError int
Declare @varMessage varchar(255)
Declare @varSPName varchar(50)

Declare @varStoredProc varchar(200)
Declare @varLogMsg  varchar(500)
Declare @varDWGroupID varchar(20)
Declare @key   varchar(30)
Declare @DetailRecords int
DECLARE @iRowCount INT


DECLARE @vcRegValue VARCHAR(255)

DECLARE @dteRunDate DATETIME
DECLARE @dtePayrollEndDate DATETIME

/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intJobRunLogID  int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 22034
 SET  @intJobID    = 2815
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode = 0
 SET  @intTrackChanges = 1
*/

SET @varStoredProc = 'sp_JobLogic_NYLife_STDFML'

SET DATEFORMAT MDY

Begin Try


/******************************************************************
  Set Run Date
*******************************************************************/
SET @varLogMsg = 'Set Run Date'

EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'JobRunDate',
       @vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
 SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)
END
ELSE
BEGIN
 SET @dteRunDate = CONVERT(datetime, @vcRegValue)
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************
  Insert data to @STDClaims
*******************************************************************/
SET @varLogMsg = 'Insert data to @STDClaims'

DECLARE @STDClaims TABLE
(
MemberID VARCHAR(20),
EmployeeID VARCHAR(20),
FirstName VARCHAR (255),
LastName VARCHAR (255),
ClaimID VARCHAR(50),
DisabilityBeginDate DATETIME,
CurrentStatus VARCHAR(10),
MaternityClaim BIT,
--SLCNTExists BIT,
--RBBExists BIT,
FMLEventID INT
)

INSERT INTO @STDClaims
SELECT DISTINCT
 [ME].[MemberID],
 [TCSInd].[EmployeeID] ,
 [ME].[NameFirst],
 [ME].[NameLast],

 [CL].[ClaimID],
  CI.DisabilityBeginDate,
 M.OCICurrentStatus,
 CASE
 WHEN (CI.PrimaryDiagnosisCode  between '630' and '676'
   OR CI.PrimaryDiagnosisCode IN ('V22','V23','V24','V25','V26','V27'))
   THEN 1 ELSE 0 END
 ,
-- CASE
 --WHEN EXISTS(SELECT TOP 1 * FROM DataIOComponentPayee WHERE mapJobID = CL.mapJobID  AND ClaimID = CL.ClaimID AND ComponentCode= 'SLCNT')
 --THEN 1 ELSE 0 END,
 -- CASE
 --WHEN EXISTS(SELECT TOP 1 * FROM DataIOComponentPayee WHERE mapJobID = CL.mapJobID  AND ClaimID = CL.ClaimID AND ComponentCode= 'RBB')
 --THEN 1 ELSE 0 END,
 STDClaim.EventID

FROM DataIOClaim CL
INNER JOIN dataioclaimantinfo CI
ON CL.ClaimID = CI.ClaimID
AND CL.mapJobID = CI.mapJobID
INNER JOIN DataIOMember ME
ON CL.MemberID = ME.MemberID
AND CL.mapJobID = ME.mapJobID
INNER JOIN DataIOClaimStatus CS
ON CL.ClaimID = CS.ClaimID
AND CL.mapJobID = CS.mapJobID
AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CL.ClaimID AND mapJobId =   CL.mapJobID )
LEFT JOIN DataIOTCSDemo TCSInd
   ON  REPLACE(ME.SSN,'-','') = TCSInd.EmployeeTaxPayerID
   AND ME.mapJobID = TCSInd.mapJobID
INNER JOIN carOCIBASClaimStatusMapping M
  ON M.BASEventCode = CS.ClaimStatusEventCode
  AND M.BASTypeCode = CS.ClaimStatusTypeCode
  AND M.BASReasonCode = CS.ClaimStatusReasonCode

LEFT JOIN DataIOFMLEventSTDClaim STDClaim ON  CL.mapJobId = STDClaim.mapJobId AND CL.ClaimId=STDClaim.ClaimId
WHERE  EXISTS(SELECT * FROM DataIOClaimStatus WHERE ClaimStatusTypeCode = 'Payinp' AND mapJobID = @intJobID AND ClaimID = CL.ClaimID )

AND CL.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************
  Insert data to @Components
*******************************************************************/
SET @varLogMsg = 'Insert data to @Components'


DECLARE @Components TABLE
(
ClaimID VARCHAR(20),
ComponentCode VARCHAR(10),
BeginDate DATETIME,
AdvicetoPayServicePercent DECIMAL (7,0)
)


INSERT INTO @Components
SELECT DISTINCT
ClaimID,
ComponentCode,
BeginDate,
CAST(AdvicetoPayServiceBenefitPercent AS DECIMAL (7,0))
FROM DataIOComponentPayee
WHERE mapJobID = @intJobID
AND ComponentCode in ('RBB','EP','BB','SLCNT')

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************
  Insert data to @FMLEvents
*******************************************************************/
SET @varLogMsg = 'Insert data to @FMLEvents'



DECLARE @FMLEvents TABLE
(

EmployeeID VARCHAR(20),
LastName VARCHAR (255),
FirstName VARCHAR (255),
EventID INT,
EventStartDate DATE,
EventStatus VARCHAR(10),
ConfirmedRTWDate DATE,
ReasonForLeaveID INT,
ReasonForLeaveDescription VARCHAR(100)  ,
STDClaimID INT
)

INSERT INTO @FMLEvents
SELECT  DISTINCT
TCSInd.EmployeeID,
EM.[LastName],
EM.[FirstName],
LV.EventID,
EV.BeginDate,
EV.OpenLeaveIndicatorCode,
CASE WHEN EV.RTWDateTypeCode='C' THEN EV.RTWDate END,
REAS.ID,
REAS.ShortDescription  ,
CL.ClaimID
FROM
DataIOFMLLeave LV
INNER JOIN
DataIOFMLEvent EV
ON LV.EventID = EV.EventID AND   LV.mapJobID = EV.mapJobID
INNER JOIN DataIOFMLRefReasonForLeave REAS ON EV.ReasonForLeaveID = REAS.ID AND EV.mapJobID = REAS.mapJobID
INNER JOIN DataIOFMLEmployee EM  ON EM.PartyID = EV.EmployeePartyID AND EM.mapJobID = @intJobID
LEFT JOIN DataIOTCSDemo TCSInd
ON  REPLACE(EM.TaxPayerID,'-','') = TCSInd.EmployeeTaxPayerID AND TCSInd.mapJobID=@intJobID
LEFT JOIN @STDClaims CL ON EV.EventID = CL.FMLEventID
WHERE
LV.mapJobID=@intJobID
AND
LV.PeriodTypeCode='FULL'
AND
LV.CurrentStatus='Approved'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************
  Insert data to @Actions
*******************************************************************/
SET @varLogMsg = 'Insert data to @Actions'

DECLARE @Actions TABLE
(
 ClaimOrEventID  int,
EventID INT,
ClaimID INT,
ActionType CHAR(2),
ReasonForAction VARCHAR(50),
BeginDate DATETIME
)


INSERT INTO @Actions
(
ClaimOrEventID,
ClaimID ,
EventID,
ActionType,
ReasonForAction,
BeginDate
)


/******************************************************************
  ZG OPEN Claim Actions (01,02,03)
*******************************************************************/

(
SELECT DISTINCT
        [CL].[ClaimID],
 [CL].[ClaimID],
 ISNULL([CL].[FMLEventID],0),
 'ZG',
 CASE
  WHEN CL.FMLEventID IS NOT NULL THEN '01'
  WHEN CL.MaternityClaim=1 THEN '02'
  WHEN CL.FMLEventID IS NULL THEN '03'
 END,
 CL.DisabilityBeginDate
FROM @STDClaims CL
WHERE
CL.CurrentStatus='Open' AND CL.DisabilityBeginDate < '01/01/2013'

-- AND SLCNTExists=1


/******************************************************************
  ZG OPEN Claim Actions (06,07,08)
*******************************************************************/
UNION

SELECT DISTINCT
  [CL].[ClaimID],
 [CL].[ClaimID],
 ISNULL([CL].[FMLEventID],0),
 'ZG',
 CASE
  WHEN (CL.FMLEventID IS NOT NULL AND CL.MaternityClaim = 0) THEN '06'
  WHEN CL.MaternityClaim = 1 THEN '07'
  WHEN (CL.FMLEventID IS NULL AND CL.MaternityClaim = 0) THEN '08'
 END ,
 CL.DisabilityBeginDate
FROM @STDClaims CL INNER JOIN @Components CMP ON CL.ClaimID = CMP.ClaimID
WHERE
CL.CurrentStatus='Open' AND CL.DisabilityBeginDate > '12/31/2012' AND AdvicetoPayServicePercent = 100 AND ComponentCode='BB'

-- AND SLCNTExists=1


/******************************************************************
  ZG OPEN Claim Actions (09,10,11)
*******************************************************************/
UNION

SELECT DISTINCT
    [CL].[ClaimID],
 [CL].[ClaimID],
 ISNULL([CL].[FMLEventID],0),
 'ZG',
 CASE
  WHEN (CL.FMLEventID IS NOT NULL AND CL.MaternityClaim = 0) THEN '09'
  WHEN CL.MaternityClaim = 1 THEN '10'
  WHEN (CL.FMLEventID IS NULL AND CL.MaternityClaim = 0) THEN '11'
 END ,
 CL.DisabilityBeginDate
FROM @STDClaims CL INNER JOIN @Components CMP ON CL.ClaimID = CMP.ClaimID
WHERE
CL.CurrentStatus='Open' AND CL.DisabilityBeginDate > '12/31/2012' AND AdvicetoPayServicePercent = 75   AND ComponentCode='BB'

-- AND SLCNTExists=1


/******************************************************************
  ZG OPEN FML Actions
*******************************************************************/
UNION

SELECT DISTINCT
      FML.EventID,
 FML.STDClaimID,
 FML.EventID,
 'ZG',
 CASE WHEN (FML.EventStartDate <'01/01/2013') THEN '01' ELSE  FML.ReasonForLeaveID END,
 NULL
FROM @FMLEvents FML
WHERE
FML.EventStatus='O' AND FML.ReasonForLeaveID IN (14,12,13)



/******************************************************************
  ZH CLOSED Claim Actions
*******************************************************************/

UNION

SELECT DISTINCT
  [CL].[ClaimID],
 [CL].[ClaimID],
 ISNULL(FML.EventID,0),
 'ZH',
 '01',
 FML.ConfirmedRTWDate

FROM @STDClaims CL
LEFT JOIN  @FMLEvents FML ON CL.FMLEventID=FML.EventID AND FML.ConfirmedRTWDate IS NOT NULL
LEFT JOIN  @Components C ON CL.ClaimId=C.ClaimID AND C.ComponentCode='RBB'
WHERE
(CL.CurrentStatus='Closed' AND CL.MaternityClaim=0)
OR
(
C.ClaimID IS NOT NULL  AND
FML.EventID IS NOT NULL AND
CL.MaternityClaim=0)



/******************************************************************
  ZH CLOSED FML Actions
*******************************************************************/
  UNION

  SELECT DISTINCT
      FML.EventID,
 ISNULL(FML.STDClaimID,0),
 FML.EventID,
 'ZH',
  CASE
  WHEN FML.ReasonForLeaveID = 12 THEN 5
  WHEN FML.ReasonForLeaveID = 13 THEN 6
  WHEN FML.ReasonForLeaveID = 14 THEN 7
  END , 
 FML.ConfirmedRTWDate
FROM @FMLEvents FML

WHERE
(FML.ConfirmedRTWDate IS NOT NULL AND FML.ReasonForLeaveID IN (14,12,13))


/******************************************************************
  ZI Approved FML Actions
*******************************************************************/

  UNION

SELECT DISTINCT
     FML.EventID,
 [CL].[ClaimID],
 ISNULL(FML.EventID,0),
 'ZI',
 RSN.ZICode,
 fml.EventStartDate

FROM @STDClaims CL
INNER JOIN @FMLEvents FML ON CL.FMLEventID=FML.EventID AND FML.ConfirmedRTWDate IS NOT NULL
INNER JOIN CARNYLifeReasonCodes RSN ON FML.ReasonForLeaveDescription = RSN.Description
LEFT JOIN @Components C ON CL.ClaimId=C.ClaimID AND C.ComponentCode='SLCNT'
WHERE
(CL.CurrentStatus='Open' AND  C.ClaimID IS NULL)



/******************************************************************
  ZJ Closed FML Actions
*******************************************************************/

UNION

SELECT DISTINCT
     FML.EventID,
 [CL].[ClaimID],
 ISNULL(FML.EventID,0),
 'ZJ',
 RSN.ZJCode ,
 fml.ConfirmedRTWDate

FROM @STDClaims CL
INNER JOIN @FMLEvents FML ON CL.FMLEventID=FML.EventID AND FML.ConfirmedRTWDate IS NOT NULL
INNER JOIN CARNYLifeReasonCodes RSN ON FML.ReasonForLeaveDescription = RSN.Description
WHERE
(CL.CurrentStatus='Closed')

)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/******************************************************************
  Header Insert
*******************************************************************/
SET @varLogMsg = 'Create Header' 

INSERT INTO DataIOGenericFMLA
([mapDataChangeDate],
 [mapJobID],
 [mapJobRunLogID],
 [mapDirectionFlag],
 [mapSystemID],
 [mapClientID],
 [mapRecordType],
 [KeyField1],
 [KeyField2],
 [KeyField3],
 [Field1],
 [Field2],
 [Field3],
 [Field4]
)

(SELECT
GetDate()
,@intJobID
,@intJobRunLogID
,'0'
,@intSystemID
,@intClientID
,'H'
,'H' --KEYFIELD1
,'H' --KEYFIELD2
,'H' --KEYFIELD3
,'H' --FIELD1
,REPLACE(CONVERT(VARCHAR(20),GETDATE(),101),'/','')  --FIELD2
,'UNUM' --FIELD3
,NULL --FIELD4

)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/******************************************************************
  Detail Insert
*******************************************************************/
SET @varLogMsg = 'Detail Insert' 

INSERT INTO DataIOGenericFMLA
([mapDataChangeDate],
 [mapJobID],
 [mapJobRunLogID],
 [mapDirectionFlag],
 [mapSystemID],
 [mapClientID],
 [mapRecordType],
 [KeyField1],
 [KeyField2],
 [KeyField3],
 [Field1],
 [Field2],
 [Field3],
 [Field4],
 [Field5],
 [Field6],
 [Field7],
 [Field8],
 [Field9]
)

(SELECT DISTINCT
GetDate()
,@intJobID
,@intJobRunLogID
,'0'
,@intSystemID
,@intClientID
,'D'
,ACT.ClaimOrEventID --KEYFIELD1
,ACT.ActionType --KEYFIELD2
,ACT.ReasonForAction --KEYFIELD3
,'D' --FIELD1
,'000000000' --FIELD2
,ISNULL(STD.EmployeeID,FML.EmployeeID) --FIELD3
,ISNULL(STD.LastName,FML.LastName) --FIELD4
,ISNULL(STD.FirstName,FML.FirstName) --FIELD5
,ACT.ActionType --FIELD6
,RIGHT('00' + ACT.ReasonForAction,2) --FIELD7
,REPLACE(CONVERT(VARCHAR(20),ACT.BeginDate,101),'/','') --FIELD8
,'12319999' --FIELD9

FROM @Actions ACT
LEFT JOIN @FMLEvents FML ON ACT.EventID = FML.EventID
LEFT JOIN @STDClaims STD ON STD.ClaimID = ACT.ClaimID
) 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

END TRY

BEGIN CATCH

      --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)


   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   /*************************************************************************
    Log Error and Conclude Job Logging to mapDataProcessorMonitor
    *************************************************************************/
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0


   RAISERROR(@varMessage, 16, 1)


End CATCH 

go
dba.stagetodbo
go
