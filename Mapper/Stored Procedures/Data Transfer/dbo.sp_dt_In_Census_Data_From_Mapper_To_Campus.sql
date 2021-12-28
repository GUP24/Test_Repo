CREATE  PROCEDURE stage.sp_dt_In_Census_Data_From_Mapper_To_Campus
			(
				@intEmployersID as int,
				@intJobsID 		as int,
				@intPrintOnly	as int = 0
			)

AS


/******************************************************************
Purpose :	This Proc will transfer data for all tables use in a census load job from Mapper 
			environment to Campus environment

Inputs  :   @vcTableName
		
Returns :   None

Authors	:	Thuy Bui			06/10/2005

History:	Thuy Bui			06/10/2005	Created

Notes:		Richard Collins		04/01/2008	Modified
			Added logic to use Dependents66 table instead of Dependents50 due to VerificationFlag

Sample:

exec 	sp_dt_In_Census_Data_From_Mapper_To_Campus	xxx
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
	
DECLARE @varLSPrefix	varchar(255)
DECLARE @varSQL			varchar(8000)

/*
DECLARE @intEmployersID as int,
		@intJobsID 		as int
		@intPrintOnly	as int = 0
		

SELECT	@intEmployersID = xxx,
		@intJobsID		= xxx,
		@intPrintOnly	= 1
*/

SET @intPrintOnly = ISNULL(@intPrintOnly, 0)


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/*************************************************************************
		Moving data from Mapper to Campus
*************************************************************************/
DECLARE Csr CURSOR FOR

SELECT	name
FROM	sys.objects
WHERE	type = 'u'

AND
(
	name like '%50'
	AND		name NOT IN (	
						'ConsolidatedPendingPersCoverage50', 
						'DependentCoverage50', 
						'DependentCoverageProductOption50', 
						'NextYearSalaries50',
						'PersonCoverage50',
						'PersonSalaryIllustration50',
						'Dependents50'
						)
)
OR  name = 'Dependents66'

ORDER BY
		name

DECLARE
    @vcName	varchar(256)


SET NOCOUNT ON


OPEN Csr

FETCH NEXT FROM Csr INTO @vcName

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN
    
    	IF(@vcName != 'Dependents66')
    	BEGIN
			-- Clean out data
			SET @varSQL = 
				'
				DELETE
				FROM	' + @varLSPrefix + '[' + @vcName + ']
				'

			IF @intPrintOnly = 1
				PRINT @varSQL
			ELSE
				EXEC(@varSQL)


			IF @@ERROR != 0 
				BEGIN
					SET		@intError = 1
					GOTO 	ERRORHANDLER
				END


			-- Insert data
			SET @varSQL = 
				'
				INSERT	INTO	' + @varLSPrefix + '[' + @vcName + ']

				SELECT	*
				FROM	' + @vcName

			IF @intPrintOnly = 1
				PRINT @varSQL
			ELSE
				EXEC(@varSQL)


			IF @@ERROR != 0 
				BEGIN
					SET		@intError = 2
					GOTO 	ERRORHANDLER
				END
		END
		ELSE
		BEGIN
		-- Clean out data
				SET @varSQL = 
					'
					DELETE
					FROM	' + @varLSPrefix + '[Dependents50]
					'

				IF @intPrintOnly = 1
					PRINT @varSQL
				ELSE
					EXEC(@varSQL)


				IF @@ERROR != 0 
					BEGIN
						SET		@intError = 1
						GOTO 	ERRORHANDLER
					END


				-- Insert data
				SET @varSQL = 
					'
					INSERT	INTO	' + @varLSPrefix + '[Dependents50]

					SELECT	*
					FROM	' + @vcName

				IF @intPrintOnly = 1
					PRINT @varSQL
				ELSE
					EXEC(@varSQL)


				IF @@ERROR != 0 
					BEGIN
						SET		@intError = 2
						GOTO 	ERRORHANDLER
			END
		END
		
    END

    FETCH NEXT FROM Csr INTO @vcName
END

CLOSE Csr
DEALLOCATE Csr



RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Deleting ' + @varSQL
			WHEN 2 THEN 'Error There was a Problem Inserting ' + @varSQL
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN




go
dba.stagetodbo
go
