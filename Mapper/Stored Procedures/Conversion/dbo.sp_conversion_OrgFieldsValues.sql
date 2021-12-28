create procedure stage.sp_conversion_OrgFieldsValues
								(
								@intEmployersID as int, 
								@intJobsID 		as int,
								@vcTableName	as varchar(100),
								@intMin			as int,
								@intMax			as int
								)

AS


/******************************************************************
Purpose :	This Proc will convert Org Field Values to an appropriate value depending on
			whether the job is an inbound or an outbound job.

Inputs  :   intEmployersID	- Employer ID
			intJobsID		- Job ID
			vcTableName		- Name of the table where conversion will take place
			intMin			- The lower bound
			intMax			- The upper bound
		
Returns :   None

Authors	:	Hung Bui	06/11/2002

History:	

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int
DECLARE	@vcTableName	varchar(100)
DECLARE	@intMin			int
DECLARE	@intMax			int

SET @intEmployersID	= 49
SET @intJobsID		= 12
SET @vcTableName	= 'BAFFInEmployees'
SET	@intMin			= 1
SET	@intMax			= 9

EXEC	sp_conversion_OrgFieldsValues @intEmployersID, @intJobsID, @vcTableName, @intMin, @intMax
*******************************************************************/

DECLARE	@intError		int
DECLARE	@intDirection	int				-- 1 == IN, 2 == OUT
DECLARE @iFieldCount	int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcSQL			varchar(4000)


SELECT	@intDirection =
			CASE Direction
				WHEN 'IN' THEN 1
				ELSE 2
			END
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

SET @iFieldCount = @intMin

IF @intDirection = 1
	WHILE @iFieldCount < @intMax + 1
		BEGIN
			SET @vcSQL = 
				'UPDATE tn
				SET 	OrgField' + CAST(@iFieldCount AS char(1)) + 'ID = cofv.OrgFieldID
				FROM	' + @vcTableName + ' AS tn
						INNER JOIN camEmployers AS ce ON ce.EmployerKey = CAST(tn.mapEmployersID as varchar)
						INNER JOIN camOrgFieldsValues31 AS cofv ON cofv.EmployersID = ce.EmployersID
							AND cofv.OrgFieldLabel = ce.OrgField' + CAST(@iFieldCount AS char(1)) + 'Label
							AND cofv.EmployerKey = tn.OrgField' + CAST(@iFieldCount AS char(1)) + 'ID
				WHERE 	tn.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
				AND		tn.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
				AND 	tn.OrgField' + CONVERT(char(1), @iFieldCount) + 'ID IS NOT NULL'

			--PRINT (@vcSQL)
			EXEC (@vcSQL)

			IF @@ERROR != 0
				BEGIN
					SET @intError = 1

					GOTO ERRORHANDLER
				END

			SET @iFieldCount = @iFieldCount + 1
		END
ELSE
	WHILE @iFieldCount < @intMax + 1
		BEGIN
			SET @vcSQL = 
				'UPDATE tn
				SET 	OrgField' + CAST(@iFieldCount AS char(1)) + ' = cofv.EmployerKey
				FROM	' + @vcTableName + ' AS tn
						INNER JOIN camEmployers AS ce ON ce.EmployerKey = CAST(tn.mapEmployersID as varchar)
						INNER JOIN camOrgFieldsValues31 AS cofv ON cofv.EmployersID = ce.EmployersID
							AND cofv.OrgFieldLabel = ce.OrgField' + CAST(@iFieldCount AS char(1)) + 'Label
							AND cofv.OrgFieldID = tn.OrgField' + CAST(@iFieldCount AS char(1)) + '
				WHERE 	tn.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
				AND		tn.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
				AND 	tn.OrgField' + CONVERT(char(1), @iFieldCount) + ' IS NOT NULL'

			--PRINT (@vcSQL)
			EXEC (@vcSQL)

			IF @@ERROR != 0
				BEGIN
					SET @intError = 1

					GOTO ERRORHANDLER
				END

			SET @iFieldCount = @iFieldCount + 1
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
			WHEN 1 THEN 'Error! There was a problem while converting OrgField' + CAST(@iFieldCount AS varchar) + '.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
