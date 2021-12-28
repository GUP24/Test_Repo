CREATE PROCEDURE stage.sp_834_DataIO_InsertIEA
								(
								@intClientID 		int, 
								@intJobID 			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intTestMode		int,
								@varIEA02			varchar(30),
								@numIsaRecordID		numeric, 
								@intDirectionFlag	int		= 0
								)


AS


/******************************************************************
Purpose :	This Proc will insert the IEA record

Inputs  :   ClientID
			JobID
		
Returns :   None

Authors	:	Bobby Viall			10/06/2010

History	:	Bobby Viall			12/22/2010
				Added mapDirectionFlag to INSERT statement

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
	
DECLARE	@intGSCount			int

SET		@intLoopID		= 222
SET		@intSegmentID	= 263



EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	SELECT	@intGSCount		= COUNT(*)
	FROM	DataIO834GS
	WHERE	mapJobID		= @intJobID
		AND	IncludeInFile	= 1




	INSERT	INTO DataIO834IEA(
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
		[IEA01_Num_Of_Incl_Funct_Group],
		[IEA02_Inter_Ctrl_Number],
		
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
		NULL,										-- [ParentRecordID]
		@intGSCount,								-- [IEA01_Num_Of_Incl_Funct_Group]
		@varIEA02,									-- [IEA02_Inter_Ctrl_Number]
		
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