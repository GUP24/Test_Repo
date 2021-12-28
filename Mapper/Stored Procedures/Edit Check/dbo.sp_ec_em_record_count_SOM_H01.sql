CREATE PROCEDURE stage.sp_ec_em_record_count_SOM_H01
	@intmapEmployersID 	int,
	@intmapJobsID 		int,
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int 	= Null,
	@intExternalReview 	int 	= Null

AS

SET NOCOUNT ON

/*
	DECLARE @intmapEmployersID		int
	DECLARE	@intmapJobsID 			int
	
	SET 	@intmapEmployersID 		= 86
	SET 	@intmapJobsID 			= 838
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

DECLARE @vcMaxChangeRecordCount as varchar(255)
DECLARE @iMaxChangeRecordCount 	as int

EXEC	sp_mapGetDBRegValue @intmapEmployersID, @intmapJobsID, 'MaxChangeRecordCount', @vcMaxChangeRecordCount OUTPUT

SET	@iMaxChangeRecordCount = CAST(ISNULL(@vcMaxChangeRecordCount, '0') AS int)

SELECT	@iRecCount = COUNT(*)
FROM	DataInStateofMichiganEM
WHERE	[mapJobsID] = @intmapJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NOT NULL

-- PRINT 	CAST(@iRecCount AS varchar)

IF @iRecCount > @iMaxChangeRecordCount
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
			WHEN 1 THEN 'The number of changed record exceed maximum number allowed of == ' + @vcMaxChangeRecordCount + '!'
		END

	--This will Raise the ERROR with the SP Name :: ERROR Message Set Above
	SET	@vcMsg = @varSPName + ' :: ' + ISNULL(@vcMsg, '')
	RAISERROR(@vcMsg, 16, 1)

	RETURN

go
dba.stagetodbo
go
