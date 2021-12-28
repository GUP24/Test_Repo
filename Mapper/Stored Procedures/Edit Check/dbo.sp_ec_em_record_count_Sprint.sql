CREATE PROCEDURE stage.sp_ec_em_record_count_Sprint
	@intmapEmployersID 	int,
	@intmapJobsID 		int,
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

SET NOCOUNT ON

/*
	DECLARE @intmapEmployersID		int
	DECLARE	@intmapJobsID 			int
	SET 	@intmapEmployersID 		= 42
	SET 	@intmapJobsID 			= 382
*/

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 				varchar(8000)
DECLARE @vcMsg 					varchar(1000)
DECLARE	@varSPName				varchar(50)

DECLARE @iRecCount				int
DECLARE @iTrailerCount			int

SELECT	@iRecCount = COUNT(*)
FROM	DataInSprintMetLife AS B
WHERE	B.[mapJobsID] = @intmapJobsID

-- PRINT 	CAST(@iRecCount AS varchar)

SELECT	@iTrailerCount = TotalRecordCount
FROM	DataInSprintMetLifeTrailer AS T
WHERE	T.[mapJobsID] = @intmapJobsID

-- PRINT 	CAST(@iTrailerCount AS varchar)

IF @iRecCount != @iTrailerCount
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'Actual record count does not matched what specified on Trailer record.'
		END

	--This will Raise the ERROR with the SP Name :: ERROR Message Set Above
	SET	@vcMsg = @varSPName + ' :: ' + ISNULL(@vcMsg, '')
	RAISERROR(@vcMsg, 16, 1)

	RETURN

go
dba.stagetodbo
go
