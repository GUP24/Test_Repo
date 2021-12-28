create procedure [dbo].[sp_CustomJobLogic_GBOPHB_S21]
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
Purpose :   GBOPHB S21 Enrollment Mailer

Returns : None

Authors : Gaye Finn 01/17/2013

History:


Notes:

*******************************************************************/

 Declare @intError int
 Declare @varMessage varchar(255)
 Declare @varSPName varchar(50)

 Declare @varStoredProc varchar(200)

 Declare @varDWGroupID varchar(20)
 Declare @key   varchar(30)
 Declare @DetailRecords int
 DECLARE @iRowCount INT
 
 
 DECLARE @dteEligibilityDate DATE
/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intJobRunLogID  int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 7024
 SET  @intJobID    = 2405
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/


BEGIN TRY


DECLARE @bAEProcess   bit
DECLARE @varLogMsg    varchar(500)
DECLARE @vcRegValue    varchar(255)
/******************************************************************
  Get AE Flag
*******************************************************************/
SET @varLogMsg = 'Get AE Date'

EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'bSwift_AE',
       @vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
 SET @bAEProcess = 0
END
ELSE
BEGIN
 IF(ISDATE(@vcRegValue) = 1)
 BEGIN
  SET @bAEProcess = 1 
  SET @dteEligibilityDate =  CONVERT(DATE, @vcRegValue)
 END
 ELSE
  SET @bAEProcess = 0
END

SET @vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

SET @varStoredProc = 'sp_CustomJobLogic_GBOPHB_S21 '

INSERT INTO DataIOESO
  (
 [mapDataChangeDate],
 [mapJobID],
 [mapJobRunLogID],
 [mapDirectionFlag],
 [mapSystemID],
 [mapClientID],
 [mapRecordType],
 [SubscriberID],
 [MemberID],
 [Class],
 [PolicyNumber],
 [Division],
 [Service],
 [SSN],
 [SSNType],
 [FirstName],
 [MiddleInitial],
 [LastName],
 [StreetAddress1],
 [StreetAddress2],
 [City],
 [State],
 [ZipCode],
 [Country],
 [MiscField1],
 [Event]
)
(SELECT DISTINCT
 GETDATE(),
 @intJobID,
 @intJobRunLogID,
 '0',
 @intSystemID,
 @intClientID,
 'D',
 [ME].[SubscriberID],
 [ME].[MemberID],
 [ME].[ClassCode],
 '00128890',
 '0001',
 'MLG',
 REPLACE(ME.SSN,'-',''),
 'SSN',
 UPPER(ME.NameFirst),
 UPPER(ME.NameMiddle),
 UPPER(ME.NameLast),
 UPPER(REPLACE(ME.Address1,',',' ')),
 UPPER(REPLACE(ME.Address2,',',' ')),
 UPPER(ME.CITY),
 UPPER(ME.[STATE]),
 SUBSTRING(ME.ZIP,1,5),
 [ME].[Country],
 [CLO].[LocationName],
 CASE WHEN @bAEProcess=0 THEN [EV].[ESOEventIndicator]  ELSE [EV].[ESOEventIndicatorAE] END



FROM DataIOMember ME
LEFT JOIN DataIOMemberAdditionalInfo MA ON ME.MemberID=MA.MemberID AND ME.mapJobID  = MA.mapJobID
INNER JOIN DataIOClientLocation CLO ON ME.LocationCode2=CLO.LocationID AND ME.mapJobID=CLO.mapJobID
INNER JOIN carGBOPHBEventMap EV ON ME.ClassCode=EV.ClassCode AND ME.LocationCode=EV.LocationCode
WHERE
ME.MapJobID = @intJobID
AND
ME.EmploymentStatusCode = 1
AND
((ME.HireDate <=@dteEligibilityDate AND @bAEProcess=1) OR ( @bAEProcess=0))

)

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

 END CATCH

go
dba.stagetodbo
go
