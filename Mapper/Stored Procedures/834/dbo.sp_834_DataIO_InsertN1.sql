CREATE PROCEDURE stage.sp_834_DataIO_InsertN1
								(
								@intClientID 		int, 
								@intJobID 			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intTestMode		int,
								@intLoopID			int,
								@intSegmentID		int,
								@varN101			varchar(30),
								@varN102			varchar(60),
								@varN103			varchar(30),
								@varN104			varchar(80),
								@numIsaRecordID		numeric,
								@numGsRecordID		numeric,
								@numStRecordID		numeric,
								@numParentRecordID	numeric,	--STRecordID 
								@intDirectionFlag	int		= 0
								)


AS


/******************************************************************
Purpose :	This Proc will insert an N1 record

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
DECLARE	@varTimeCode		varchar(15)


EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	INSERT	INTO DataIO834N1(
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
		[N101_Entity_ID_Code],
		[N102_Name],
		[N103_ID_Code_Qualifier],
		[N104_ID_Code],
		[N105_Entity_Relat_Code],
		[N106_Entity_ID_Code],
		
		[IncludeInFile],
		[ArchiveData]
		)
	VALUES
		(
		@intClientID,							-- [mapClientID]
		@intJobID,								-- [mapJobID]
		@intSystemID,							-- [mapSystemID]
		@intJobRunLogID,						-- [mapJobRunLogID]
		@intDirectionFlag,						-- [mapDirectionFlag]
		--RecordID,								-- [RecordID]
		
		@intLoopID,								-- [mapLoopID]
		@intSegmentID,							-- [mapSegmentID]
		0,										-- [SegmentRepeatCount]
		@numIsaRecordID,						-- [IsaRecordID]
		@numGsRecordID,							-- [GsRecordID]
		@numStRecordID,							-- [StRecordID]
		@numParentRecordID,						-- [ParentRecordID]
		@varN101,								-- [N101_Entity_ID_Code]
		@varN102,								-- [N102_Name]
		@varN103,								-- [N103_ID_Code_Qualifier]
		@varN104,								-- [N104_ID_Code]
		NULL,									-- [N105_Entity_Relat_Code]
		NULL,									-- [N106_Entity_ID_Code]
		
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