CREATE PROCEDURE stage.sp_834_DataIO_InsertBGN
								(
								@intClientID 		int, 
								@intJobID 			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intTestMode		int,
								@varBGN01			varchar(30),
								@varBGN08			varchar(30),
								@intSendTimeCode	int,
								@numIsaRecordID		numeric,
								@numGsRecordID		numeric,
								@numStRecordID		numeric,
								@numParentRecordID	numeric,	--GsRecordID
								@intDirectionFlag	int		= 0
								)


AS


/******************************************************************
Purpose :	This Proc will insert the BGN record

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
DECLARE	@varTimeCode		varchar(15)


SET		@intLoopID		= 203
SET		@intSegmentID	= 202



EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN
		SET	@varDate = CONVERT(varchar,GetDate(),112)
		SET	@varTime = CONVERT(varchar,GetDatE(),108)

		SET	@varTime = REPLACE(@varTime,':','')
		SET	@varTime = LEFT(@varTime,6)
		
		IF (@intSendTimeCode = 1)
			SET	@varTimeCode = 'ET'
		ELSE
			SET	@varTimeCode = ''

		INSERT	INTO DataIO834BGN(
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
			[BGN01_TS_Purpose_Code],
			[BGN02_Reference_Ident],
			[BGN03_Date],
			[BGN04_Time],
			[BGN05_Time_Code],
			[BGN06_Reference_Ident],
			[BGN07_Transaction_Type_Code],
			[BGN08_Action_Code],
			[BGN09_Security_Level_Code],
			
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
			@numStRecordID,							-- [StRecordID]
			@numParentRecordID,						-- [ParentRecordID]
			@varBGN01,								-- [BGN01_TS_Purpose_Code]
			@intJobRunLogID,						-- [BGN02_Reference_Ident]
			@varDate,								-- [BGN03_Date]
			@varTime,								-- [BGN04_Time]
			@varTimeCode,							-- [BGN05_Time_Code]
			NULL,									-- [BGN06_Reference_Ident]
			NULL,									-- [BGN07_Transaction_Type_Code]
			@varBGN08,								-- [BGN08_Action_Code]
			NULL,									-- [BGN09_Security_Level_Code]
			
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