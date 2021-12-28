CREATE PROCEDURE stage.sp_834_DataIO_InsertDuplicateSTLoop
								(
								@intJobID 			int,
								@intDirectionFlag	int		= 0
								)


AS


/******************************************************************
Purpose :	This Proc will insert a duplicate ST segment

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

DECLARE	@intSegmentRepeatCount	int
DECLARE	@varST02				varchar(50)
DECLARE	@intST02				int
DECLARE	@numSTRecordID			numeric

/****************************************
	Get Incrementing Numbers
****************************************/
SELECT	TOP 1 
		@intSegmentRepeatCount  = SegmentRepeatCount,
		@varST02				= ST02_TS_Control_Number
FROM	DataIO834ST
WHERE	mapJobID				= @intJobID
ORDER BY RecordID DESC
		
IF ISNUMERIC(@varST02) = 0
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
	
SET	@intST02 = CAST(@varST02 as int) + 1						--Increment the ST Counter

SET	@varST02 = REPLICATE('0', 4-Len(CAST(@intST02 as varchar))) + CAST(@intST02 as varchar)

SET	@intSegmentRepeatCount = @intSegmentRepeatCount + 1			--Increment the Segment Repeat Counter


/** Create a temp table with the ST Record **/
SELECT	TOP 1 *
INTO	#tmpDOST
FROM	DataIO834ST
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlag
ORDER BY RecordID DESC

/** Create a temp table with the SE Record **/
SELECT	TOP 1 *
INTO	#tmpDOSE
FROM	DataIO834SE
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlag
ORDER BY RecordID DESC


INSERT	INTO DataIO834ST(
			[mapClientID],
			[mapJobID],
			[mapSystemID],
			[mapJobRunLogID],
			[mapDirectionFlag],
			--[RecordID],
			[MemberID],
			[SubscriberID],
			[IsSubscriber],
			
			[mapLoopID],
			[mapSegmentID],
			[SegmentRepeatCount],
			[IsaRecordID],
			[GsRecordID],
			[StRecordID],
			[ParentRecordID],
			[ST01_TS_ID_Code],
			[ST02_TS_Control_Number],
			
			[ProcessOrder],
			[IncludeInFile],
			[ArchiveData]
	)
	(
	SELECT TOP 1
			[mapClientID],					-- [mapClientID]
			[mapJobID],						-- [mapJobID]
			[mapSystemID],					-- [mapSystemID]
			[mapJobRunLogID],				-- [mapJobRunLogID]
			[mapDirectionFlag],				-- [mapDirectionFlag]
			--RecordID,						-- [RecordID],
			[MemberID],						-- [MemberID]
			[SubscriberID],					-- [SubscriberID]
			[IsSubscriber],					-- [IsSubscriber]
			
			[mapLoopID],					-- [mapLoopID]
			[mapSegmentID],					-- [mapSegmentID]
			@intSegmentRepeatCount,			-- [SegmentRepeatCount],
			[IsaRecordID],					-- [IsaRecordID]
			[GsRecordID],					-- [GsRecordID]
			NULL,							-- [StRecordID],
			[ParentRecordID],				-- [ParentRecordID]
			[ST01_TS_ID_Code],				-- [ST01_TS_ID_Code]
			@varST02,						-- [ST02_TS_Control_Number]
			
			[ProcessOrder],					-- [ProcessOrder]
			1,								-- [IncludeInFile]
			1								-- [ArchiveData]
	FROM	#tmpDOST
	)

SET	@numSTRecordID = @@IDENTITY


/***
Update the ST RecordID withthe Ident
***/
UPDATE 	DataIO834ST
SET		StRecordID	= @@IDENTITY
WHERE	RecordID	= @@IDENTITY


	INSERT	INTO DataIO834SE(
			[mapClientID],
			[mapJobID],
			[mapSystemID],
			[mapJobRunLogID],
			[mapDirectionFlag],
			--[RecordID],
			[MemberID],
			[SubscriberID],
			[IsSubscriber],
			
			[mapLoopID],
			[mapSegmentID],
			[SegmentRepeatCount],
			[IsaRecordID],
			[GsRecordID],
			[StRecordID],
			[ParentRecordID],
			[SE01_Number_Of_Inc_Segs],
			[SE02_TS_Control_Number],
			
			[ProcessOrder],
			[IncludeInFile],
			[ArchiveData]
	)
	(
	SELECT TOP 1
			[mapClientID],					-- [mapClientID]
			[mapJobID],						-- [mapJobID]
			[mapSystemID],					-- [mapSystemID]
			[mapJobRunLogID],				-- [mapJobRunLogID]
			[mapDirectionFlag],				-- [mapDirectionFlag]
			--RecordID,						-- [RecordID],
			[MemberID],						-- [MemberID]
			[SubscriberID],					-- [SubscriberID]
			[IsSubscriber],					-- [IsSubscriber]
			
			[mapLoopID],					-- [mapLoopID]
			[mapSegmentID],					-- [mapSegmentID]
			@intSegmentRepeatCount,			-- [SegmentRepeatCount],
			[IsaRecordID],					-- [IsaRecordID]
			[GsRecordID],					-- [GsRecordID]
			@numSTRecordID,					-- [StRecordID],
			@numSTRecordID,					-- [ParentRecordID],
			0,								-- [SE01_Number_Of_Inc_Segs],
			@varST02,						-- [SE02_TS_Control_Number]
			
			[ProcessOrder],					-- [ProcessOrder]
			1,								-- [IncludeInFile],
			1								-- [ArchiveData]
	FROM	#tmpDOSE
	)


/****************************
	Drop the Temp Tables
*****************************/
DROP TABLE #tmpDOST
DROP TABLE #tmpDOSE

RETURN @numSTRecordID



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
			WHEN 1 THEN 'Error inserting the Duplicate ST Segment'
			WHEN 2 THEN 'The ST02 Segment is not a number'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN