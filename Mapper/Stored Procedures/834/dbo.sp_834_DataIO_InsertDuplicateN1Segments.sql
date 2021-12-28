CREATE PROCEDURE stage.sp_834_DataIO_InsertDuplicateN1Segments
						(
						@intJobID 			int,
						@intSourceStID 		int,
						@intCopyStID 		int,
						@intDirectionFlag	int		= 0
						)


AS


/******************************************************************
Purpose :	This Proc will insert duplicate N1 segments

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

INSERT INTO DataIO834N1
	(
	[mapClientID],
	[mapJobID],
	[mapSystemID],
	[mapJobRunLogID],
	[mapDirectionFlag],
--	[RecordID],
	[MemberID],
	[SubscriberID],
	[IsSubscriber],
	
	[mapLoopID],
	[mapSegmentID],
	[mapDMTableID],
	[LoopRepeatCount],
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
	
	[ProcessOrder],
	[IncludeInFile],
	[ArchiveData]
	
	)
SELECT
	[mapClientID],					-- [mapClientID]
	[mapJobID],						-- [mapJobID]
	[mapSystemID],					-- [mapSystemID]
	[mapJobRunLogID],				-- [mapJobRunLogID]
	[mapDirectionFlag],				-- [mapDirectionFlag]
--	[RecordID],						-- [RecordID]
	[MemberID],						-- [MemberID]
	[SubscriberID],					-- [SubscriberID]
	[IsSubscriber],					-- [IsSubscriber]
	
	[mapLoopID],					-- [mapLoopID]
	[mapSegmentID],					-- [mapSegmentID]
	[mapDMTableID],					-- [mapDMTableID]
	[LoopRepeatCount],				-- [LoopRepeatCount]
	[SegmentRepeatCount],			-- [SegmentRepeatCount]
	[IsaRecordID],					-- [IsaRecordID]
	[GsRecordID],					-- [GsRecordID]
	@intCopyStID,					-- [StRecordID]
	@intCopyStID,					-- [ParentRecordID]
	[N101_Entity_ID_Code],			-- [N101_Entity_ID_Code]
	[N102_Name],					-- [N102_Name]
	[N103_ID_Code_Qualifier],		-- [N103_ID_Code_Qualifier]
	[N104_ID_Code],					-- [N104_ID_Code]
	[N105_Entity_Relat_Code],		-- [N105_Entity_Relat_Code]
	[N106_Entity_ID_Code],			-- [N106_Entity_ID_Code]
	
	1,    							-- [ProcessOrder]
	1,    							-- [IncludeInFile]
	1    							-- [ArchiveData]
FROM 	DataIO834N1
WHERE 	mapJobID			= @intJobID
	AND	StRecordID			= @intSourceStID
	AND	mapSegmentID		IN (205,206,207)
	AND	IncludeInFile		= 1
	AND	mapDirectionFlag	= @intDirectionFlag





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
			WHEN 1 THEN 'Error inserting the Duplicate N1 Segment'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN