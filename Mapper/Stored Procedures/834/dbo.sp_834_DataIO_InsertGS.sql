CREATE PROCEDURE Stage.sp_834_DataIO_InsertGS
								(
								@intClientID 		int, 
								@intJobID 			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intTestMode		int,
								@varGS01			varchar(30),
								@varGS02			varchar(30),
								@varGS03			varchar(30),
								@varGS06			varchar(30),
								@varGS07			varchar(30),
								@varGS08			varchar(30),
								@numIsaRecordID		numeric,
								@numParentRecordID	numeric,	--IsaRecordID 
								@intDirectionFlag	int		= 0
								)


AS


/******************************************************************
Purpose :	This Proc will insert the GS record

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

SET		@intLoopID		= 202
SET		@intSegmentID	= 264



EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	SET	@varDate = CONVERT(varchar,GetDate(),112)
	SET	@varTime = CONVERT(varchar,GetDatE(),108)

	SET	@varTime = REPLACE(@varTime,':','')
	SET	@varTime = LEFT(@varTime,6)
	

	INSERT	INTO DataIO834GS(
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
		[ParentRecordID],
		[GS01_Functional_ID_Code],
		[GS02_Application_Sends_Code],
		[GS03_Application_Recs_Code],
		[GS04_Date],
		[GS05_Time],
		[GS06_Group_Ctrl_Number],
		[GS07_Responsible_Agency_Code],
		[GS08_Ver_Release_ID_Code],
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
		@numParentRecordID,						-- [ParentRecordID]
		@varGS01,								-- [GS01_Functional_ID_Code]
		@varGS02,								-- [GS02_Application_Sends_Code]
		@varGS03,								-- [GS03_Application_Recs_Code]
		@varDate,								-- [GS04_Date]
		@varTime,								-- [GS05_Time]
		@varGS06,								-- [GS06_Group_Ctrl_Number]
		@varGS07,								-- [GS07_Responsible_Agency_Code]
		@varGS08,								-- [GS08_Ver_Release_ID_Code]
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