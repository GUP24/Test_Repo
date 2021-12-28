SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_OrgFieldsValues_Reverse    Script Date: 4/5/2002 10:25:30 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_OrgFieldsValues_Reverse]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_OrgFieldsValues_Reverse]
GO

CREATE procedure [dbo].[sp_br_OrgFieldsValues_Reverse]
	@intEmployersId 	int, 
	@intJobId 		int,
	@varTableName 	varchar(30),
	@varColumnName 	varchar(30)

/******************************************************************
Purpose :   This will Update the table passed in, and the Column Passed in
			with what is in 'camOrgFieldsValues'
			This table should be updated before this proc is run to 
			make sure that it holds the latest data.
			Otherwise we could get to it with a linked server
			
			ex.
			OrgField1 Contains Department info.  in the Campus table we need to 
			have the ID it relates to.  This proc will get the value that should 
			be associated with it using the Label that we pass in to Get (Like Department)
		
Inputs  :   EmployersID
			JobID
			The table to execute the changes on
			Column that should be updated
			Field Label that will be used to filter the camOrgFieldsValues
		
Returns :   None
*******************************************************************/

AS

DECLARE @iErrNo 		int

DECLARE @vcMsg 		varchar(1000)
DECLARE @varSQL 		varchar(1000)
DECLARE @varErrorWhere  	varchar(1600)
DECLARE @varFldLabel  	varchar(30)

SET NOCOUNT ON

IF UPPER(RIGHT(@varColumnName, 2)) = 'ID'
	SET @varFldLabel = LEFT(@varColumnName, LEN(@varColumnName) - 2) + 'Label'
ELSE
	SET @varFldLabel = @varColumnName + 'Label'

SET @varSQL = 'UPDATE 	INPT
		SET 		INPT.' + @varColumnName + ' = COFV.EmployerKey
		FROM 		' + @varTableName + ' AS INPT 
					INNER JOIN camEmployers AS ce ON ce.EmployerKey = INPT.mapEmployersID
					INNER JOIN camOrgFieldsValues31 COFV ON ce.EmployersID = COFV.EmployersID
						AND UPPER(LTRIM(RTRIM(COFV.OrgFieldLabel))) = UPPER(ce.' + @varFldLabel + ')
						AND UPPER(LTRIM(RTRIM(COFV.OrgFieldID))) = UPPER(LTRIM(RTRIM(INPT.' +  @varColumnName + ')))
		WHERE 	INPT.mapEmployersID = ' + CONVERT(VARCHAR(20), @intEmployersId) + '
		AND 		INPT.mapJobsID = ' + CONVERT(VARCHAR(20), @intJobId) + '
	      	AND 		ISNULL(INPT.ERRORFLAG, ''0'') = ''0''
		AND 		INPT.' + @varColumnName + ' IS NOT NULL'

-- PRINT @varSQL
EXEC(@varSQL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END
/*
SET @varErrorWhere = 'FROM ' + @varTableName + ' P WHERE P.' + @varColumnName + ' IS NULL OR LTRIM(P.' + @varColumnName + ') = '''''

--Error Logging 
SET @varSQL = 'UPDATE ' + @varTableName + '
		SET ERRORFLAG = 1 
		 WHERE ' + @varColumnName + ' IS NULL OR ltrim(' + @varColumnName + ') = '''''

-- PRINT @varSQL
EXEC(@varSQL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

exec sp_ec_genErr @intJobId, @varColumnName, @varTableName, 'mandatory_value', @varErrorWhere
                     
IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 3

		GOTO ERRORHANDLER
	END
*/
RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_br_OrgFieldsValues_Reverse :: Cannot update value using SQL statement ' + char(13) + @varSQL

			WHEN 2 THEN 'sp_br_OrgFieldsValues_Reverse :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSQL

			WHEN 2 THEN 'sp_br_OrgFieldsValues_Reverse :: Cannot execute sp_ec_genErr'
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN









GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

