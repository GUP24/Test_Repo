CREATE PROCEDURE stage.sp_834_DataIO_InsertDuplicateTrxPolicyNum
						(
							@intJobID 			int,
							@intSourceStID 		int,
							@intCopyStID 		int, 
							@intDirectionFlag	int		= 0
						)


AS


/******************************************************************
Purpose :	This Proc will insert a duplicate REF Transaction Policy Number segment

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


INSERT INTO DataIO834REF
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
		[REF01_Reference_Ident_Qual],
		[REF02_Reference_Ident],
		[REF03_Description],
		[REF04_Reference_Identifier],
		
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
		[REF01_Reference_Ident_Qual],		-- [REF01_Reference_Ident_Qual]
		[REF02_Reference_Ident],			-- [REF02_Reference_Ident]
		[REF03_Description],				-- [REF03_Description]
		[REF04_Reference_Identifier],		-- [REF04_Reference_Identifier]
		
		1,									-- [ProcessOrder]
		1,									-- [IncludeInFile]
		1									-- [ArchiveData]
FROM 	DataIO834REF
WHERE 	mapJobID			= @intJobID
	AND	StRecordID			= @intSourceStID
	AND	mapSegmentID		= 203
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
			WHEN 1 THEN 'Error inserting the Duplicate REF Transaction Policy Number Segment'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN