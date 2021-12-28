CREATE PROCEDURE stage.sp_834_DataIO_InsertDuplicateBGN
						(
						@intJobID 			int,
						@intSourceStID		int,
						@intCopyStID 		int, 
						@intDirectionFlag	int		= 0
						)


AS


/******************************************************************
Purpose :	This Proc will insert a duplicate BGN segment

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

INSERT INTO DataIO834BGN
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
	[BGN01_TS_Purpose_Code],
	[BGN02_Reference_Ident],
	[BGN03_Date],
	[BGN04_Time],
	[BGN05_Time_Code],
	[BGN06_Reference_Ident],
	[BGN07_Transaction_Type_Code],
	[BGN08_Action_Code],
	[BGN09_Security_Level_Code],
	
	[ProcessOrder],
	[IncludeInFile],
	[ArchiveData]
	)
SELECT
	[mapClientID],						-- [mapClientID]
	[mapJobID],							-- [mapJobID]
	[mapSystemID],						-- [mapSystemID]
	[mapJobRunLogID],					-- [mapJobRunLogID]
	[mapDirectionFlag],					-- [mapDirectionFlag]
--	[RecordID],							-- [RecordID]
	[MemberID],							-- [MemberID]
	[SubscriberID],						-- [SubscriberID]
	[IsSubscriber],						-- [IsSubscriber]
	
	[mapLoopID],						-- [mapLoopID]
	[mapSegmentID],						-- [mapSegmentID]
	[mapDMTableID],						-- [mapDMTableID]
	[LoopRepeatCount],					-- [LoopRepeatCount]
	[SegmentRepeatCount],				-- [SegmentRepeatCount]
	[IsaRecordID],						-- [IsaRecordID]
	[GsRecordID],						-- [GsRecordID]
	@intCopyStID,						-- [StRecordID]
	@intCopyStID,						-- [ParentRecordID]
	[BGN01_TS_Purpose_Code],			-- [BGN01_TS_Purpose_Code]
	[BGN02_Reference_Ident],			-- [BGN02_Reference_Ident]
	[BGN03_Date],						-- [BGN03_Date]
	[BGN04_Time],						-- [BGN04_Time]
	[BGN05_Time_Code],					-- [BGN05_Time_Code]
	[BGN06_Reference_Ident],			-- [BGN06_Reference_Ident]
	[BGN07_Transaction_Type_Code],		-- [BGN07_Transaction_Type_Code]
	[BGN08_Action_Code],				-- [BGN08_Action_Code]
	[BGN09_Security_Level_Code],		-- [BGN09_Security_Level_Code]
	
	1,									-- [ProcessOrder]
	1,									-- [IncludeInFile]
	1									-- [ArchiveData]
FROM 	DataIO834BGN
WHERE 	mapJobID			= @intJobID
	AND	StRecordID			= @intSourceStID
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
			WHEN 1 THEN 'Error inserting the Duplicate BGN Segment'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN