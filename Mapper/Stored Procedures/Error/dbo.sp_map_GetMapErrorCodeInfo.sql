create procedure stage.sp_map_GetMapErrorCodeInfo(	@varSPName 			varchar(100),
						@intMapErrorCodesID		int		OUTPUT,
						@chrErrorTypeDefault		char(1)		OUTPUT,
						@intInternalReviewDefault	int		OUTPUT,
						@intExternalReviewDefault	int		OUTPUT
						)

 

AS



DECLARE	@intMapErrorCodesID_Temp	int
DECLARE	@chrErrorTypeDefault_Temp	char(1)
DECLARE	@intInternalReviewDefault_Temp	int
DECLARE	@intExternalReviewDefault_Temp	int



SELECT	@intMapErrorCodesID_Temp	= mapErrorCodesID,
	@chrErrorTypeDefault_Temp 	= ErrorTypeDefault,
	@intInternalReviewDefault_Temp	= InternalReviewDefault,
	@intExternalReviewDefault_Temp	= ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(RTRIM(LTRIM(StoredProcedure))) = LOWER(RTRIM(LTRIM(@varSPName)))

--Return the Vars
IF	@@ROWCOUNT = 0
	BEGIN
	Return -1
	END
ELSE
	BEGIN
	SET	@intMapErrorCodesID 		= @intMapErrorCodesID_Temp
	SET	@chrErrorTypeDefault 		= @chrErrorTypeDefault_Temp
	SET	@intInternalReviewDefault 	= @intInternalReviewDefault_Temp
	SET	@intExternalReviewDefault	= @intExternalReviewDefault_Temp
	Return 0
	END
	


go
dba.stagetodbo
go
