SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_IllogicalDateCondition_HireDate_TermDate    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_IllogicalDateCondition_NewHire_ClassDate_HireDate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_IllogicalDateCondition_NewHire_ClassDate_HireDate]
GO

CREATE procedure [dbo].[sp_ec_IllogicalDateCondition_NewHire_ClassDate_HireDate]
	@intJobsID 				int
/*	@varTableName 			varchar(255),
	@varBeginDateFieldName	varchar(255),
	@varEndDateFieldName 	varchar(255),
	@varErrorType 			char(1) = Null,
	@intInternalReview 		int = Null,
	@intExternalReview 		int = Null,
	@intPrintSQLOnly		int = 0
*/
						
/******************************************************************
Purpose :   This will check to see if a new hire has Hire Date = Class Date
		
Inputs  :   EmployersID
			JobID
			The Table to be affected
			The Begin Date in the Record - Hire Date
			The End Date in the Record - Class Date
		
Returns :   None

Author	:	Richard W Collins		12/13/2005

History :	Richard W Collins		09/18/2008		TD #3114 (BAEDI) and ITG #88683
*******************************************************************/

AS

DECLARE @varErrorType 			char(1)
DECLARE	@intInternalReview 		int
DECLARE @intExternalReview 		int
DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 				varchar(8000)
DECLARE @vcMsg 					varchar(1000)


SET @varErrorType 		= NULL
SET @intInternalReview 	= NULL
SET @intExternalReview 	= NULL



SET NOCOUNT ON


--Error Logging 
SELECT  @intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_IllogicalDateCondition_NewHire_ClassDate_HireDate'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


UPDATE  BAFFEM
SET 	[ErrorFlag] = @intmapErrorCodesID
FROM 	BAFFInEmployees BAFFEM
		INNER JOIN	Persons50 P		ON	BAFFEM.[mapJobsID]		=		P.[mapJobsID]
									AND	BAFFEM.[SSN]			=		P.[SSN]
									-- TD #3114 (replaced alias P with BAFFEM
									AND	Cast(ISNULL(BAFFEM.[ClassDate], '') as datetime)  != Cast(ISNULL(BAFFEM.[HireDate], '') as datetime)
									AND	(
											P.[CampusPersonsID]	IS NULL	OR		--	New Hire
											ISNULL(P.[ChangeFlag], '') = 'R'	--	Rehire
										)
WHERE 	BAFFEM.[mapJobsID] = @intJobsID


UPDATE  P
SET 	[ChangeFlag] = 'E'
FROM 	BAFFInEmployees BAFFEM
		INNER JOIN	Persons50 P		ON	BAFFEM.[mapJobsID]		=		P.[mapJobsID]
									AND	BAFFEM.[SSN]			=		P.[SSN]
									-- TD #3114 (replaced alias P with BAFFEM
									AND	Cast(ISNULL(BAFFEM.[ClassDate], '') as datetime)  != Cast(ISNULL(BAFFEM.[HireDate], '') as datetime)
									AND	(
											P.[CampusPersonsID]	IS NULL	OR		--	New Hire
											ISNULL(P.[ChangeFlag], '') = 'R'	--	Rehire
										)
WHERE 	BAFFEM.[mapJobsID] = @intJobsID


INSERT INTO mapErrors
SELECT  @intJobsID, 
		@intmapErrorCodesID, 
		BAFFEM.RecordID, 
		'ClassDate', 
		'BAFFInEmployees', 
		Null, 
		@varErrorType, 
		@intInternalReview, 
		@intExternalReview
FROM 	BAFFInEmployees AS BAFFEM
WHERE 	BAFFEM.[mapJobsID] = @intJobsID
AND		[ErrorFlag] = @intmapErrorCodesID


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_IllogicalDateCondition_NewHire_ClassDate_HireDate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_IllogicalDateCondition_NewHire_ClassDate_HireDate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN










GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

