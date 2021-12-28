CREATE PROCEDURE stage.sp_834_DataIO_InsertN1_1000C_TPABrokerName
								(
								@intClientID 		int, 
								@intJobID 			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intTestMode		int,
								@varN101			varchar(30),
								@varN102			varchar(60),
								@varN103			varchar(30),
								@varN104			varchar(80),
								@numIsaRecordID		numeric,
								@numGsRecordID		numeric,
								@numStRecordID		numeric,
								@numParentRecordID	numeric		--STRecordID
								)


AS


/******************************************************************
Purpose :	This Proc will insert the N1 1000C TPABrokerName record

Inputs  :   ClientID
			JobID
		
Returns :   None

Authors	:	Bobby Viall			10/06/2010

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@varDate			varchar(30)
DECLARE	@varTime			varchar(30)
DECLARE	@varTestMode		varchar(5)

DECLARE	@intValidSegment	int
DECLARE	@varTimeCode		varchar(15)

DECLARE	@intLoopID			int
DECLARE	@intSegmentID		int

DECLARE	@numRecordID		numeric

SET		@intLoopID		= 206
SET		@intSegmentID	= 207


EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	EXEC @numRecordID = sp_834_DataIO_InsertN1		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, 
													@intLoopID, 
													@intSegmentID, 
													@varN101, 
													@varN102, 
													@varN103, 
													@varN104, 
													@numIsaRecordID, @numGsRecordID, @numStRecordID, @numParentRecordID
	
	RETURN @numRecordID

	END



IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem inserting the record.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN