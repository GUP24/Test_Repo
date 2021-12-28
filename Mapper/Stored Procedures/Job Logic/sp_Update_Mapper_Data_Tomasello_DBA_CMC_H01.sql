CREATE PROCEDURE [STAGE].[sp_Update_Mapper_Data_Tomasello_DBA_CMC_H01]
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS

/******************************************************************
Purpose :	This Proc will perform any remaining data updates for the 
			CMC Demo load to Campus

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	08/21/2007	TD #2468 (BAEDI) and ITG #40602
			Added to incorporate OrgField9 logic
History:	

Notes:			

Sample:

EXEC 		sp_Update_Mapper_Data_Tomasello_DBA_CMC_H01 	86, 854
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


DECLARE	@intTotalEmp	int
DECLARE	@intTotalTrmEmp	int

DECLARE @varMaxTermPct	varchar(255)

DECLARE @varLogMsg		varchar(200)
DECLARE @varStoredProc 	varchar(200)

DECLARE	@intLogLoadID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 86
	SET @intJobsID 				= 854
*/


SET @varStoredProc = 'sp_Update_Mapper_Data_Tomasello_DBA_CMC_H01'

EXEC sp_dp_GetLoadLogID @intEmployersID, @intJobsID, @intLogLoadID OUTPUT


/******************************************************************
		Org field 9:  
		Map to personOrgValue.OrgField9ID = BAFF 1
******************************************************************/
SET @varLogMsg = 'Org field 9 - Map everyone to BAFF 1'


UPDATE	Org
SET		[OrgField9ID]	= 	COrg.[OrgFieldID]
FROM	Persons50 AS PM
		INNER JOIN PersonOrgValue50 AS Org	
			ON	Org.[EmployersID]		=	PM.[EmployersID]
			AND	Org.[PersonsID]			=	PM.[PersonsID]
			AND	Org.[OrgField9ID] 		IS  NULL		
		LEFT JOIN camOrgFieldsValues31 AS COrg
			ON	COrg.[EmployersID]		=	Org.[EmployersID]
			AND	COrg.[OrgFieldLabel]	=	'Plane.Biz Class ID'
			AND	COrg.[EmployerKey]		=	'1'
WHERE	PM.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the ERROR Message in the var
	SELECT @varMessage = 
		CASE 
			WHEN @intError = 99 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@@ERROR as varchar)
		END

	--This will Raise the ERROR with the SP Name :: ERROR Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
