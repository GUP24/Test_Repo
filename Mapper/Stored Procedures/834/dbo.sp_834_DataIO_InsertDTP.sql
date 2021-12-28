CREATE PROCEDURE stage.sp_834_DataIO_InsertDTP
								(
								@intClientID 		int, 
								@intJobID 			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intTestMode		int,
								@intLoopID			int,
								@intSegmentID		int,
								@varDTP01			varchar(30),
								@varDTP03			varchar(30),
								@numIsaRecordID		numeric,
								@numGsRecordID		numeric,
								@numStRecordID		numeric,
								@numParentRecordID	numeric,	--STRecordID
								@intDirectionFlag	int		= 0
								)


AS


/******************************************************************
Purpose :	This Proc will insert the DTP record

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
DECLARE	@varTimeCode		varchar(15)


EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN
		INSERT	INTO DataIO834DTP(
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
		VALUES
			(
			@intClientID,							-- [mapCientID]
			@intJobID,								-- [mapJobID]
			@intSystemID,							-- [mapSystemID]
			@intJobRunLogID,						-- [mapJobRunLogID
			@intDirectionFlag,						-- [mapDirectionFlag]]
			--RecordID,								-- [RecordID]
			
			@intLoopID,								-- [mapLoopID]
			@intSegmentID,							-- [mapSegmentID]
			0,										-- [SegmentRepeatCount]
			@numIsaRecordID,						-- [IsaRecordID]
			@numGsRecordID,							-- [GsRecordID]
			@numStRecordID,							-- [StRecordID]
			@numParentRecordID,						-- [ParentRecordID]
			@varDTP01,								-- [DTP01_Date_Time_Qualifier]
			'D8',									-- [DTP02_Date_Time_Format_Qual]
			@varDTP03,								-- [DTP03_Date_Time_Period]
			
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