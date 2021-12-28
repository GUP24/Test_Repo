CREATE PROCEDURE stage.sp_834_DataIO_InsertGE
								(
								@intClientID 		int, 
								@intJobID 			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intTestMode		int,
								@varGE02			varchar(30),
								@numIsaRecordID		numeric,
								@numGsRecordID		numeric,	
								@numParentRecordID	numeric,		--IsaRecordID 
								@intDirectionFlag	int		= 0
								)


AS


/******************************************************************
Purpose :	This Proc will insert the GE record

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
	
DECLARE	@intSTCount			int

SET		@intLoopID		= 221
SET		@intSegmentID	= 265



EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	SELECT	@intSTCount = COUNT(*)
	FROM	DataIO834ST
	WHERE	mapJobID		= @intJobID
		AND	IncludeInFile	= 1



	INSERT	INTO DataIO834GE(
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
		[GE01_Number_Of_TS_Included],
		[GE02_Group_Ctrl_Number],
		
		[IncludeInFile],
		[ArchiveData]
		)
	VALUES
		(
		@intClientID,								-- [mapClientID]
		@intJobID,									-- [mapJobID]
		@intSystemID,								-- [mapSystemID]
		@intJobRunLogID,							-- [mapJobRunLogID]
		@intDirectionFlag,							-- [mapDirectionFlag]
		--RecordID,									-- [RecordID]
		
		@intLoopID,									-- [mapLoopID]
		@intSegmentID,								-- [mapSegmentID]
		0,											-- [SegmentRepeatCount]
		@numIsaRecordID,							-- [IsaRecordID]
		NULL,										-- [GsRecordID]
		NULL,										-- [StRecordID]
		@numParentRecordID,							-- [ParentRecordID]
		@intSTCount,								-- [GE01_Number_Of_TS_Included]
		@varGE02,									-- [GE02_Group_Ctrl_Number]
		
		1,											-- [IncludeInFile]
		1											-- [ArchiveData]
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