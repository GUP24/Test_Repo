   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_populate_UserName_Password]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_populate_UserName_Password]
GO



CREATE PROCEDURE [dbo].[sp_populate_UserName_Password]
	(
		@intEmployersID as int, 
		@intJobsID 		as int,
		@iPrintOnly		as int
	)

AS

/******************************************************************
Purpose :	This Proc will do a 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		12/02/2005

History:	

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= xx
SET		@intJobsID 		= xx

exec 	dbo.sp_populate_UserName_Password 	@intEmployersID, 
											@intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@iCensusLoadUserFlag	int
DECLARE	@imapServerAddressesID	int
DECLARE	@iEmployersID			int

DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varLSPrefix			varchar(500)

DECLARE	@varSQL					varchar(8000)

DECLARE @DB_Inc 				varchar(20)
DECLARE @vcServer 				varchar(50)
DECLARE @vcDB 					varchar(50)
DECLARE @vcDirection			varchar(3)
DECLARE @vcTableName			varchar(255)

DECLARE @SQL 					varchar(1000)
DECLARE @SQL1 					nvarchar(1000)
DECLARE @paramdef 				nvarchar(1000)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@iPrintOnly			int
	
	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xx
	SET		@iPrintOnly			= 1
*/


SET NOCOUNT ON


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
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


SELECT	@vcDirection = [Direction]
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

SELECT	@iEmployersID			=	[EmployersID],
		@iCensusLoadUserFlag 	= 	[CensusLoadUserFlag]
FROM	camEmployers
WHERE	EmployerKey = CAST(@intEmployersID AS varchar)


IF @iCensusLoadUserFlag = 1
	 BEGIN
		IF @vcDirection = 'IN'
			BEGIN
				SET @vcTableName = 'BAFFInEmployees'
				
				SELECT	@vcServer 	= 	ServerName,
						@vcDB		=	DataBaseName
				FROM	mapServerAddresses AS SA
						INNER JOIN mapJobs AS J	ON	J.[mapJobsID]	= 	@intJobsID
				WHERE	SA.[mapServerAddressesID]	=	J.[DestServerAddressID]
			END				
		ELSE
			BEGIN
				SET @vcTableName = 'DataOutBAFFEmployees'
				
				SELECT	@vcServer 	= 	ServerName,
						@vcDB		=	DataBaseName
				FROM	mapServerAddresses AS SA
						INNER JOIN mapJobs AS J	ON	J.[mapJobsID]	= 	@intJobsID
				WHERE	SA.[mapServerAddressesID]	=	J.[SourceServerAddressID]
			END
		

		Set @SQL =  '
					Select 	@DB_Inc = IncCampusDatabaseName 
					from 	[' + @vcServer + '].[' + @vcDB + '].[dbo].[eeDatabaseName]
					'

		Set @SQL1 = N'' + ltrim(@SQL)+''

		Set @paramdef = N' @DB_Inc varchar(50) OutPut'

		-- select @SQL1
		Exec sp_executesql @SQL1, @paramdef, @DB_Inc Output

	
		SET @varSQL = 
			'
			UPDATE	tn
			SET		[InitialUserName] = L.[UserName],
					[InitialPassword] = L.[Password]
			FROM	' + @vcTableName + ' AS tn
					INNER JOIN [' + @vcServer + '].[' + @vcDB + '].[dbo].[Persons]	AS P	ON 	P.[EmployersID]	=	' + CAST(@iEmployersID AS varchar) + '
																							AND	P.[SSN]			=	tn.[SSN]	
					INNER JOIN [' + @vcServer + '].[' + @DB_Inc + '].[dbo].[Logon]	AS L	ON 	L.[LogonID]		=	P.[LogonID]
			WHERE	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar)

		IF @iPrintOnly = 1
			PRINT @varSQL
		ELSE
			EXEC(@varSQL)
	END


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

