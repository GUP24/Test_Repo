CREATE PROCEDURE stage.sp_834_DataIO_InsertDuplicateFileEffDate
						(
						@intJobID 			int,
						@intSourceStID		int,
						@intCopyStID 		int, 
						@intDirectionFlag	int		= 0
						)


AS


/******************************************************************
Purpose :	This Proc will insert a duplicate DTP record for File Effective Date

Inputs  :   ClientID
			JobID
		
Returns :   None

Authors	:	Bobby Viall			01/28/2011

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varLogMsg			varchar(500)

DECLARE	@varDate			varchar(30)
DECLARE	@varTime			varchar(30)
DECLARE	@varTestMode		varchar(5)


SET @varLogMsg	= 'Inserting Duplicate DTP File Effective Date'

INSERT INTO DataIO834DTP(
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
			[DTP01_Date_Time_Qualifier],
			[DTP02_Date_Time_Format_Qual],
			[DTP03_Date_Time_Period],
			
			[IncludeInFile],
			[ArchiveData]
			)
	SELECT	[mapClientID],							-- [mapClientID]
			[mapJobID],								-- [mapJobID]
			[mapSystemID],							-- [mapSystemID]
			[mapJobRunLogID],						-- [mapJobRunLogID]
			[mapDirectionFlag],						-- [mapDirectionFlag]
			--RecordID,								-- [RecordID]
			
			[mapLoopID],							-- [mapLoopID]
			[mapSegmentID],							-- [mapSegmentID]
			[SegmentRepeatCount],					-- [SegmentRepeatCount]
			[IsaRecordID],							-- [IsaRecordID]
			[GsRecordID],							-- [GsRecordID]
			@intCopyStID,							-- [StRecordID]
			@intCopyStID,							-- [ParentRecordID]
			[DTP01_Date_Time_Qualifier],			-- [DTP01_Date_Time_Qualifier]
			[DTP02_Date_Time_Format_Qual],			-- [DTP02_Date_Time_Format_Qual]
			[DTP03_Date_Time_Period],				-- [DTP03_Date_Time_Period]
			
			1,										-- [IncludeInFile]
			1										-- [ArchiveData]
	FROM 	DataIO834DTP
	WHERE 	mapJobID		= @intJobID
		AND	StRecordID		= @intSourceStID
		AND	mapSegmentID	= 204
		AND	IncludeInFile	= 1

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
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN