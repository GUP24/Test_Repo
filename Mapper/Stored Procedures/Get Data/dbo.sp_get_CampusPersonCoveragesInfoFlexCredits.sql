SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_CampusPersonCoveragesInfo    Script Date: 4/5/2002 10:25:37 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_CampusPersonCoveragesInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_CampusPersonCoveragesInfo]
GO

CREATE procedure [dbo].[sp_get_CampusPersonCoveragesInfo] (
											@intEmployersId int,
			     							@intJobsID int)
			     
/******************************************************************
Purpose :   This will retrieve the Person Coverage Information from Campus 

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   a record set

Authors :	Hung Bui 				09/23/2002		Created
			
			Richard W Collins 		10/04/2005		Modified
			Expanded to include Goal Amount and Volume on Flex Credits processing per TD #250 (BAEDI)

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
	SELECT	APC.[PersonsCoverageID], APC.[GoalAmount],	APC.[Volume]
	FROM 	' + @varLSPrefix + '[AppPersonCoverage] AS APC
			INNER JOIN ' + @varLSPrefix + '[Persons] AS P 
				ON P.PersonsID = APC.PersonsID
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL 
				ON EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN ' + @varLSPrefix + '[Employers] E 
				ON E.EmployersID = EL.EmployersID
	WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
	AND		EL.LocationFlag = 0
	
	UNION
	
	SELECT	PC.[PersonsCoverageID], PC.[GoalAmount], PC.[Volume]
	FROM 	' + @varLSPrefix + '[PersonCoverage] AS PC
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
	     RAISERROR('Cannot retrieve Employee Coverage information from Campus.', 16, 1)
   	end 


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

