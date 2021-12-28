SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_OrgFieldsValues_PLI    Script Date: 4/5/2002 10:25:30 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_OrgFieldsValues_PLI]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_OrgFieldsValues_PLI]
GO

CREATE procedure [dbo].[sp_br_OrgFieldsValues_PLI]
	@intEmployersId 	int, 
	@intJobId 		int,
	@varTableName 	varchar(30),
	@varColumnName 	varchar(30),
	@varColumnVal 		varchar(30)

/******************************************************************
Purpose :   	This will Update the OrgField column that contain nulls to the passed in value
		
Inputs  :   	EmployersID
		JobID
		The table to execute the changes on
		Column that should be updated
		Column value that should be used
		
Returns :   	None

Authors:		Hung Bui	Created	09/24/2001
*******************************************************************/

AS

DECLARE @iErrNo		int

DECLARE @varSQL 		varchar(1000)
DECLARE @varErrorWhere  	varchar(1600)
DECLARE @vcMsg		varchar(1000)

SET NOCOUNT ON

SET @varSQL = 'UPDATE INPT
	       	SET INPT.' + @varColumnName + ' = ''' + @varColumnVal + '''
	        	FROM ' + @varTableName + ' INPT
	        	WHERE INPT.mapEmployersID = ' + CONVERT(VARCHAR(20), @intEmployersId) + '
	     	AND INPT.mapJobsID = ' + CONVERT(VARCHAR(20), @intJobId) + '
		AND INPT.' + @varColumnName + ' IS NULL'

-- PRINT @varSQL
EXEC(@varSQL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_br_OrgFieldsValues_PLI :: Cannot update value using SQL statement ' + char(13) + @varSQL
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

