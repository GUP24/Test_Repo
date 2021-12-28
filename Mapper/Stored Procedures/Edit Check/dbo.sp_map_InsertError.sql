CREATE PROCEDURE stage.sp_map_InsertError(	@intJobsID		int,
					@varSPName 		varchar(100),
					@intRecordID		int,
					@varColumnName		varchar(255),
					@varTableName		varchar(255),
					@varCampusData		varchar(500)	= NULL,
					@chrErrorType 		char(1) 	= NULL,
					@intInternalReview 	int 		= NULL,
					@intExternalReview 	int 		= NULL
					)

AS


DECLARE	@intMapErrorCodesID		int
DECLARE	@chrErrorTypeDefault		char(1)
DECLARE	@intInternalReviewDefault	int
DECLARE	@intExternalReviewDefault	int
DECLARE	@intReturn			int



--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	@varSPName,
						@intMapErrorCodesID		OUTPUT,
						@chrErrorTypeDefault		OUTPUT,
						@intInternalReviewDefault	OUTPUT,
						@intExternalReviewDefault	OUTPUT
						

--If They Passed in Vars, we will overwride them
IF @chrErrorType IS NOT NULL 
	SET @chrErrorTypeDefault = @chrErrorType

IF @intInternalReview IS NOT NULL
	SET @intInternalReviewDefault = @intInternalReview
	
IF @intExternalReview IS NOT NULL
	SET @intExternalReviewDefault = @intExternalReview
	
	
INSERT INTO mapErrors
	(
	mapJobsID,
	mapErrorCodesID,
	RecordID,
	ColumnName,
	TableName,
	CampusData,
	ErrorType,
	InternalReview,
	ExternalReview
	)
	Values
	(
	@intJobsID,
	@intMapErrorCodesID,
	@intRecordID,
	@varColumnName,
	@varTableName,
	@varCampusData,
	@chrErrorTypeDefault,
	@intInternalReviewDefault,
	@intExternalReviewDefault
	)
	




go
dba.stagetodbo
go
