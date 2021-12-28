CREATE PROCEDURE Stage.sp_834_DataIO_InsertST
								(
								@intClientID 		int, 
								@intJobID 			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intTestMode		int,
								@varST02			varchar(30) = NULL,
								@numIsaRecordID		numeric,
								@numGsRecordID		numeric,
								@numParentRecordID	numeric,		--GsRecordID
								@intDirectionFlag	int		= 0
								)


AS


/******************************************************************
Purpose :	This Proc will insert the ST record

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
	
DECLARE	@intGSCount			int

SET		@intLoopID		= 203
SET		@intSegmentID	= 201



EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	/**********
	Get the appropriate ST ID
	**********/
	IF	@varST02 IS NULL
		BEGIN			
			--Get the Max + 1 for the specified GS Loop
			SELECT	@varST02 = CAST((MAX(ISNULL(ST02_TS_Control_Number,0)) + 1) as varchar)
			FROM	DataIO834ST
			WHERE	mapJobID	= @intJobID
				AND	GsRecordID	= @numGsRecordID
			
			--If the ST was not found, default it to 0001
			IF	@varST02 IS NULL
				SET	@varST02 = '0001'
				
			--Prefix the info with zero's
			IF	LEN(@varST02) < 4
				SET	@varST02 = RIGHT(('0000' + @varST02),4)
			
		END
		
	INSERT	INTO DataIO834ST(
		[mapClientID],
		[mapJobID],
		[mapSystemID],
		[mapJobRunLogID],
		[mapDirectionFlag],
		--[RecordID],
		
		[mapLoopID],
		[mapSegmentID],
		[SegmentRepeatCount],
		[ISARecordID],
		[GSRecordID],
		
		[ParentRecordID],
		[ST01_TS_ID_Code],
		[ST02_TS_Control_Number],
		
		[IncludeInFile],
		[ArchiveData]
		
		)
	VALUES
		(
		@intClientID,							-- [mapEmployersID]
		@intJobID,								-- [mapJobsID]
		@intSystemID,							-- [mapSystemID]
		@intJobRunLogID,						-- [mapFileLoadLogID]
		@intDirectionFlag,						-- [mapDirectionFlag]
		--RecordID,								-- [RecordID]
		
		@intLoopID,								-- [mapLoopID]
		@intSegmentID,							-- [mapSegmentID]
		0,										-- [SegmentRepeatCount]
		@numIsaRecordID,						-- [IsaRecordID]
		@numGsRecordID,							-- [GsRecordID]
		
		@numParentRecordID,						-- [ParentRecordID]
		'834',									-- [ST01_TS_ID_Code]
		@varST02,								-- [ST02_TS_Control_Number]
		
		1,										-- [IncludeInFile]
		1										-- [ArchiveData]
		)
	
	RETURN @@IDENTITY


	IF @@ERROR != 0 
		BEGIN
			SET @intError = 1

			GOTO ERRORHANDLER
		END


	/***********************************************
		Update the ST RecordID with the Identity
	***********************************************/
	UPDATE 	DataIO834ST
	SET		StRecordID	= @@IDENTITY
	WHERE	RecordID	= @@IDENTITY
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 2

			GOTO ERRORHANDLER
		END
	
	END


RETURN



ERRORHANDLER:
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem inserting the record.'
			WHEN 2 THEN 'Error: There was a problem updating the record.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN