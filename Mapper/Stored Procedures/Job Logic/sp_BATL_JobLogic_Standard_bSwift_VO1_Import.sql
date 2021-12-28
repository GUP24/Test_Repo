CREATE PROCEDURE [STAGE].sp_BATL_JobLogic_Standard_bSwift_VO1_Import
(
	@intClientID    as int,
	@intJobID      as int,
	@intSystemID  as int,
	@intJobRunLogID  as int,
	@intTestMode    as int,
	@intAuditMode    as int,
	@intTrackChanges as int
)

AS

/******************************************************************
Purpose : This Proc will run logic for standard bSwift VO1 files

Inputs  :   ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges

Returns	:   None

Authors	:	Jeremy Gannaway		03/19/2013

History	:	

Notes	:

*******************************************************************/

DECLARE @intError		int
DECLARE @varMessage		varchar(255)
DECLARE @varSPName		varchar(50)

DECLARE @varStoredProc  varchar(200)
DECLARE @varLogMsg		varchar(500)
DECLARE @vcRegValue		varchar(255)
DECLARE @intBSClientID	int
/*
DECLARE @intClientID  int
DECLARE @intJobID   int
DECLARE @intJobRunLogID  int
DECLARE @intTestMode  int
DECLARE @intAuditMode  int
DECLARE @intTrackChanges int
DECLARE @intSystemID  int

SET  @intClientID  = 7044
SET  @intJobID    = 2901
SET  @intJobRunLogID  = -1
SET  @intTestMode   = 1
SET  @intAuditMode  = 0
SET  @intTrackChanges = 0
SEt  @intSystemID  = 3

exec sp_BATL_JobLogic_Standard_bSwift_VO1_Import
       @intClientID    ,
       @intJobID      ,
       @intSystemID  ,
       @intJobRunLogID  ,
       @intTestMode    ,
       @intAuditMode    ,
       @intTrackChanges
*/

SET @varStoredProc = 'sp_BATL_JobLogic_Standard_bSwift_VO1_Import'

BEGIN TRY

/*************************************************************************
  Replace SSN with bSwift EmployeeID
*************************************************************************/
SET @varLogMsg = 'Replace SSN with bSwift EmployeeID'

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'UseBSwiftEEID',
							@vcRegValue OUTPUT
							
IF (@vcRegValue = '1')
BEGIN
	--Make sure there is data from bSwift
	IF NOT EXISTS (SELECT 1 FROM bSwiftEmployeeInfo WHERE mapClientID = @intClientID)
	BEGIN      
		SET @varMessage ='There is no BSwift Data Found for this client'       
		RAISERROR(@varMessage , 16, 1)        
	END   

	UPDATE D
	SET Field1 = EI.EmployeeID
	FROM DataIOGenericBSWIFT D
		INNER JOIN bSwiftMember bME
			ON D.mapClientID = bME.mapClientID
			AND D.Field1 = REPLACE(bME.ssn,'-','')
		INNER JOIN bSwiftEmployeeInfo EI
			ON bME.userID = EI.userID
			AND bME.mapClientID = EI.mapClientID
	WHERE D.mapJobID = @intJobID
END

END TRY
BEGIN CATCH
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	SET @varMessage = 'Error Number is:' + Cast(ERROR_NUMBER() as varchar)
	SET @varMessage = @varMessage + ';Error Message is: ' + ERROR_MESSAGE()
	SET @varMessage = @varMessage + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	 Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	RAISERROR(@varMessage, 16, 1)
END CATCH;

go
dba.stagetodbo
go
