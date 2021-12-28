CREATE PROCEDURE stage.sp_br_CVS_New_Hire(
												@intEmployersID as int,
												@intJobsID 		as int
											)
AS

/******************************************************************
Purpose :   This Proc will create mapExecuteStatements for CVS single
			sign ons for new hires - to be updated in Campus

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala			04/23/2010			Created		QC# 3775

History:	
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int

DECLARE	@varSQL					varchar(8000)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 131
	SET @intJobsID 				= 1322
*/

SET NOCOUNT ON

/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  @intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


BEGIN

DECLARE Csr CURSOR FOR

SELECT 	P.[CampusPersonsID], 
		RIGHT(E.[EmployerKey],7)
FROM 	Persons50 AS P
		INNER JOIN BAFFInEmployees AS E ON	E.[mapJobsID]	=	P.[mapJobsID]
										AND E.[SSN]			=	P.[SSN]
WHERE 	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID] IS NOT NULL
AND		E.[EmployerKey] IS NOT NULL
AND		P.[ChangeFlag] = 'I'

DECLARE
    @iCampusPersonsID			int,
    @vcInitialUserName			varchar(255)


SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @iCampusPersonsID, @vcInitialUserName

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN
		SET @varSQL = 
			'
			EXEC	[dbo].[Stp_UpdateUserNamePasswordForPersons] ' + CAST(@iCampusPersonsID AS varchar) + ', -99, ''' + @vcInitialUserName + ''', '''', 0
			'

		INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
		VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
    END
	
	FETCH NEXT FROM Csr INTO @iCampusPersonsID, @vcInitialUserName
END

CLOSE Csr
DEALLOCATE Csr

END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
