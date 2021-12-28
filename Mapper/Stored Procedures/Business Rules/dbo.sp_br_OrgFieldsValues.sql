CREATE procedure  stage.sp_br_OrgFieldsValues 
	@intEmployersId int, 
	@intJobId int,
	@varTableName varchar(30),
	@varColumnName varchar(30),
	@varFieldLabel varchar(30)

/******************************************************************
Purpose :   	This will Update the table passed in, and the Column Passed in
		with what is in 'camOrgFieldsValues'
		This table should be updated before this proc is run to 
			make sure that it holds the latest data.
			Otherwise we could get to it with a linked server
			
		ex.
			OrgField1 Contains Department info.  in the Campus table we need to 
			have the ID it relates to.  This proc will get the value that should 
			be associated with it using the Label that we pass in to Get (Like Department)
		
Inputs  :   	EmployersID
		JobID
		The table to execute the changes on
		Column that should be updated
		Field Label that will be used to filter the camOrgFieldsValues
		
Returns :   	None
*******************************************************************/

AS

DECLARE @iErrNo		int

DECLARE @varSQL 		varchar(1000)
DECLARE @varErrorWhere  	varchar(1600)
DECLARE @vcMsg		varchar(1000)
DECLARE @varFldLabel  	varchar(30)

SET NOCOUNT ON

SET @varFldLabel = LEFT(@varColumnName, LEN(@varColumnName) - 2) + 'Label'

-- PRINT 'sp_br_OrgFieldsValues, TableName: ' + @varTableName + ', ColumnName: ' + @varColumnName + ', FieldLabel: ' + @varFieldLabel

SET @varSQL = 'UPDATE 	INPT
	       	SET 		INPT.' + @varColumnName + ' = COFV.OrgFieldID 
	        	FROM 		' + @varTableName + ' AS INPT 
					INNER JOIN camEmployers AS ce ON ce.EmployerKey = ''' + CAST(@intEmployersId AS VARCHAR) + '''
					INNER JOIN camOrgFieldsValues31 COFV ON ce.EmployersID = COFV.EmployersID
	        	WHERE 	INPT.mapEmployersID = ' + CAST(@intEmployersId AS varchar) + '
	     	AND 		INPT.mapJobsID = ' + CAST(@intJobId as varchar) + '
	      	AND 		ISNULL(INPT.ERRORFLAG, ''0'') = ''0''
		AND 		INPT.' + @varColumnName + ' IS NOT NULL
		AND 		UPPER(LTRIM(RTRIM(COFV.OrgFieldLabel))) = UPPER(ce.' + @varFldLabel + ')
		AND 		UPPER(LTRIM(RTRIM(COFV.EmployerKey))) = UPPER(LTRIM(RTRIM(INPT.' +  @varColumnName + ')))'

-- PRINT @varSQL
EXEC (@varSQL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END

/*
SET @varErrorWhere = 'FROM ' + @varTableName + ' P WHERE P.' + @varColumnName + ' IS NULL OR LTRIM(P.' + @varColumnName + ') = '''''

-- Error Logging 
SET @varSQL = 'UPDATE ' + @varTableName +
		' SET ERRORFLAG = 1 
		 WHERE ' + @varColumnName + ' IS NULL OR LTRIM(' + @varColumnName + ') = '''''

-- PRINT @varSQL
EXEC(@varSQL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

EXEC sp_ec_genErr @intJobId, @varColumnName, @varTableName, 'mandatory_value', @varErrorWhere
                       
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
			WHEN 1 THEN 'sp_br_OrgFieldsValues :: Cannot update value using SQL statement ' + char(13) + @varSQL

			WHEN 2 THEN 'sp_br_OrgFieldsValues :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSQL

			WHEN 2 THEN 'sp_br_OrgFieldsValues :: Cannot execute sp_ec_genErr'
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN





















go
dba.stagetodbo
go
