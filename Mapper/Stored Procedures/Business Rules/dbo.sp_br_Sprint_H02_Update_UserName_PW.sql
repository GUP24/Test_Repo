create procedure stage.sp_br_Sprint_H02_Update_UserName_PW
(
	@intEmployersID	as	int,
	@intJobsID 		as 	int
)


AS

/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		06/07/2006

History:	

Notes:		Sprint/NexTel is using InfoField8 for NextTel Employee UserName creation
			Current rule is Employers.UniqueKey + InfoField8

Sample:

exec 	sp_br_Sprint_H02_Update_UserName_PW	@intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@vcSQL			varchar(8000)

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  @intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT


DECLARE Csr CURSOR FOR

SELECT 	P.[LogonID],
		E.[UniqueKey],
		M.[InfoField8]
FROM	PersonInfoValue50 AS M
		INNER JOIN PersonInfoValueCampus AS C	ON	C.[mapJobsID]	=	M.[mapJobsID]
												AND	C.[PersonsID]	=	M.[CampusPersonsID]
												AND	ISNULL(C.[InfoField8], '')	!=	ISNULL(M.[InfoField8], '')
		INNER JOIN camEmployers AS E			ON	E.[EmployersID]	=	M.[EmployersID]
		INNER JOIN PersonsCampus AS P			ON	P.[mapJobsID]	=	M.[mapJobsID]
												AND	P.[PersonsID]	=	C.[PersonsID]
WHERE	M.[mapJobsID] = @intJobsID
AND		M.[CampusPersonsID] IS NOT NULL
AND		M.[ChangeFlag] = 'U'
AND		M.[InfoField8] IS NOT NULL

DECLARE
    @iLogonID		as 	int,
    @vcUniqueKey	as	varchar(8),
    @vcInfoField8	as	varchar(200)
    

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @iLogonID, @vcUniqueKey, @vcInfoField8

WHILE (@@fetch_status <> -1)
	BEGIN

		IF (@@FETCH_STATUS <> -2)

		BEGIN
			SET @vcSQL = 
				'
				UPDATE	L
				SET		[UserName]	=	''' + @vcUniqueKey + @vcInfoField8 + '''
				FROM	Campus_Inc..Logon AS L
				WHERE	L.[LogonID] = ' + CAST(@iLogonID AS varchar)
				
				
			INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
			VALUES(@intEmployersID, @intJobsID, @intLSServerAddressesID, @vcSQL, 0)
		END

		FETCH NEXT FROM Csr INTO @iLogonID, @vcUniqueKey, @vcInfoField8
	END

CLOSE Csr
DEALLOCATE Csr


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
			WHEN 1 THEN 'Error There was a Problem create mapExecuteStatements.'
			ELSE 'Encountered unknown error.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
