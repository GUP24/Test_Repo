SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_CampusPersonsLevelCoverageInfo    Script Date: 4/5/2002 10:25:37 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_CampusPersonsLevelCoverageInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_CampusPersonsLevelCoverageInfo]
GO

CREATE procedure [dbo].[sp_get_CampusPersonsLevelCoverageInfo] (
											@intEmployersId int,
			     							@intJobsId int)
			     
/******************************************************************
Purpose :   This will retrieve the Person Level Coverage Information from Campus 

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   a record set

Authors :	Hung Bui 		04/01/2003		Created
*******************************************************************/

AS

set nocount on

DECLARE @intErrNo 		int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix	varchar(255)

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT


SELECT @varSql = 
	'
	SELECT	PC.[PersonsCoverageID], 
			PC.[PersonsID],
			PC.[LevelFlag]
	FROM 	' + @varLSPrefix + '[PersonsLevelCoverage] AS PC
			INNER JOIN ' + @varLSPrefix + '[Persons] AS P 
				ON P.PersonsID = PC.PersonsID
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL 
				ON EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN ' + @varLSPrefix + '[Employers] E 
				ON E.EmployersID = EL.EmployersID
	WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
	AND		EL.LocationFlag = 0
	'
			
			
	EXEC(@varSql)

	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
         		GOTO ERRHANDLER
      		END


ERRHANDLER:

   	IF @intErrNo = 0
	begin		
	     RAISERROR('Cannot retrieve Employee Level Coverage information from Campus.', 16, 1)
   	end 


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

