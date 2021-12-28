CREATE PROCEDURE [dbo].[sp_exec_post_data_load_scripts](	@intEmployersID as int,
							@intJobsID as int)

AS

/******************************************************************
Purpose :   	This Proc will process addition scripts after data is loaded onto campus

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Hung Bui	

History:		Hung Bui	11/12/2001	Created
		
*******************************************************************/

DECLARE @intErrorCode 		int 
DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName	varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(255)
DECLARE @varSQL			varchar(8000)
DECLARE @varMsg			varchar(255)
DECLARE @varDentalID		varchar(30)
DECLARE @intCampusEmployersID	int

/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  @intJobsID, DEFAULT ,@varLSServerName OUTPUT,@varLSDatabaseName OUTPUT,@intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

IF @intLSCurrentDatabase = 1
	SET @varLSPrefix = ''
ELSE	
	SET @varLSPrefix = '[' + @varLSServerName + '].[' + @varLSDatabaseName + '].[dbo].'

SELECT 	@intCampusEmployersID = EmployersID
FROM 		camEmployers
WHERE 	EmployerKey = @intEmployersID

/*
IF @intEmployersID = 49		-- PLI
	BEGIN
	            	-- Run Dental Script for PLI
		SET @varDentalID = '2'
		SET @varSQL = 'EXEC ' + @varLSPrefix + 'sp_insert_dental_coverage ''' + CAST(@intEmployersID AS varchar) + ''', ''' + @varDentalID + ''''

		-- PRINT @varSQL
		EXEC(@varSQL)

		IF @@ERROR != 0
			BEGIN
				SET @intErrorCode = 1
				GOTO ERRORHANDLER
			END

		SET @varSQL = 'EXEC ' + @varLSPrefix + 'stp_RecalculateAppPersonCostsByEmployer ' + CAST(@intCampusEmployersID AS varchar)

		-- PRINT @varSQL
		EXEC(@varSQL)

		IF @@ERROR != 0
			BEGIN
				SET @intErrorCode = 3
				GOTO ERRORHANDLER
			END

		SET @varSQL = 'EXEC ' + @varLSPrefix + 'stp_RecalculateCostsByEmployer ' + CAST(@intCampusEmployersID AS varchar)

		-- PRINT @varSQL
		EXEC(@varSQL)

		IF @@ERROR != 0
			BEGIN
				SET @intErrorCode = 4
				GOTO ERRORHANDLER
			END

		-- Run NextYearSalaries Script
		SET @varSQL = 'EXEC ' + @varLSPrefix + 'sp_insert_next_year_salaries ''' + CAST(@intEmployersID AS varchar) + ''''

		-- PRINT @varSQL
		EXEC(@varSQL)


		IF @@ERROR != 0
			BEGIN
				SET @intErrorCode = 2
				GOTO ERRORHANDLER
			END
	END
ELSE
	*/

IF @intEmployersID != 49		-- PLI
	BEGIN
		-- Run NextYearSalaries Script
		SET @varSQL = 'EXEC ' + @varLSPrefix + 'sp_insert_next_year_salaries ''' + CAST(@intEmployersID AS varchar) + ''''

		-- PRINT @varSQL
		EXEC(@varSQL)


		IF @@ERROR != 0
			BEGIN
				SET @intErrorCode = 2
				GOTO ERRORHANDLER
			END
	END

RETURN

ERRORHANDLER:
	SELECT @varMsg = 
		CASE @intErrorCode
			WHEN 1 THEN 'Error running Dental script.'

			WHEN 2 THEN 'Error running Next Year Salaries script.'

			WHEN 3 THEN 'Error running stp_RecalculateAppPersonCostsByEmployer script.'

			WHEN 4 THEN 'Error running stp_RecalculateCostsByEmployer script.'

			ELSE 'Unknown error.'
		END

		RAISERROR(@varMsg, 16, 1)
	RETURN







go
dba.stagetodbo
go
