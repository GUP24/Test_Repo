CREATE PROCEDURE stage.sp_834_DataIO_InsertSE
								(
								@intClientID 		int, 
								@intJobID 			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intTestMode		int,
								@varSE02			varchar(30) = NULL,
								@numIsaRecordID		numeric,
								@numGsRecordID		numeric,
								@numStRecordID		numeric,
								@numParentRecordID	numeric,		--GsRecordID
								@intDirectionFlag	int		= 0
								)


AS


/******************************************************************
Purpose :	This Proc will insert the SE record

Inputs  :   ClientID
			JobID
		
Returns :   None

Authors	:	Bobby Viall			10/06/2010

History	:	Bobby Viall			12/22/2010
				Added [mapDirectionFlag] to the INSERT statement

Notes	:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@varDate			varchar(30)
DECLARE	@varTime			varchar(30)
DECLARE	@varTestMode		varchar(5)

DECLARE	@intValidSegment	int
DECLARE	@intLoopID			int
DECLARE	@intSegmentID		int
	
DECLARE	@intSegmentCount	int

SET		@intLoopID		= 220
SET		@intSegmentID	= 261



EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	/*************************
	Get the Counts of the Segments within
	*************************/
	EXEC @intSegmentCount = sp_834_DataIO_GetSegmentCountForSE		@intClientID, 
																	@intJobID, 
																	@numStRecordID

	/****************
	IF the SE02 IS NULL we will pull this value from the ST record
	****************/
	IF	@varSE02 IS NULL
		BEGIN
			
			--Pull it from the ST record
			SELECT	@varSE02 = ST02_TS_Control_Number
			FROM	DataIO834ST
			WHERE	mapJobID = @intJobID
				AND	RecordID = @numStRecordID
		
		END
		
	--Insert the value into the SE record		
	INSERT	INTO DataIO834SE(
		[mapClientID],
		[mapJobID],
		[mapSystemID],
		[mapJobRunLogID],
		[mapDirectionFlag],
		--[RecordID],
		
		[mapLoopID],
		[mapSegmentID],
		[SegmentRepeatCount],
		[IsaRecordID],
		[GsRecordID],
		[StRecordID],
		[ParentRecordID],
		[SE01_Number_Of_Inc_Segs],
		[SE02_TS_Control_Number],
		
		[IncludeInFile],
		[ArchiveData]
		)
	VALUES
		(
		@intClientID,							-- [mapClientID]
		@intJobID,								-- [mapJobID]
		@intSystemID,							-- [mapSystemID]
		@intJobRunLogID,						-- [mapJobRunLogID
		@intDirectionFlag,						-- [mapDirectionFlag]]
		--RecordID,								-- [RecordID]
		
		@intLoopID,								-- [mapLoopID]
		@intSegmentID,							-- [mapSegmentID]
		0,										-- [SegmentRepeatCount]
		@numIsaRecordID,						-- [IsaRecordID]
		@numGsRecordID,							-- [GsRecordID]
		@numStRecordID,							-- [StRecordID]
		@numStRecordID,--numParentRecordID,		-- [ParentRecordID]
		@intSegmentCount,						-- [SE01_Number_Of_Inc_Segs]
		@varSE02,								-- [SE02_TS_Control_Number]
		
		1,										-- [IncludeInFile]
		1										-- [ArchiveData]
		)
	
	RETURN @@IDENTITY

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