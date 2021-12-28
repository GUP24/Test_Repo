CREATE PROCEDURE stage.sp_Update_Mapper_Data_Orion_M01
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS

/******************************************************************
Purpose :	This Proc will perform OrgField9 data mapping for the 
			inbound M01 data.

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	10/09/2006	Created

History:	Richard W Collins	12/31/2007	TD #2722 
			Corrected GetLoadLogID procedure to use correct version
			sp_dp_GetCurrentLoadLogID 

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Orion_M01 95, 938
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


DECLARE	@intTotalEmp	int
DECLARE	@intTotalTrmEmp	int

DECLARE @varMaxTermPct	varchar(255)

DECLARE @varLogMsg		varchar(200)

DECLARE	@intLogLoadID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 95
	SET @intJobsID 				= 938
*/

-- Get Latest LoadLogID

--TD #2722
EXEC sp_dp_GetCurrentLoadLogID  @intJobsID, @intLogLoadID OUTPUT


/******************************************************************
		Org field 9:  
		If Class Baff Code = 50 then personOrgValue.OrgField9ID = 8630
		If Class Baff Code = 70 then personOrgValue.OrgField9ID = 8629
		
******************************************************************/
SET @varLogMsg = 'Org field 9 - Class Baff Code = 50 (Semi-Monthly)'


UPDATE	Org
SET		[OrgField9ID]	= 	COrg.[OrgFieldID]
FROM	Persons50 AS PM
		INNER JOIN camClasses AS C				ON	C.[EmployersID]		=	PM.[EmployersID]
												AND	C.[eeClassID]		=	PM.[eeClassID]
												AND	C.[EmployerKey]		= 	'50'
		INNER JOIN PersonOrgValue50 AS Org		ON	Org.[EmployersID]	=	PM.[EmployersID]
												AND	Org.[PersonsID]		=	PM.[PersonsID]
												AND	Org.[OrgField9ID] 	IS  NULL
		LEFT JOIN camOrgFieldsValues31 AS COrg	ON	COrg.[EmployersID]	=	Org.[EmployersID]
												AND	COrg.[OrgFieldLabel]	=	'plane.biz class'
												AND	COrg.[EmployerKey]	=	'2'
WHERE	PM.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'sp_Update_Mapper_Data_SDCC_H01', @varLogMsg


SET @varLogMsg = 'Org field 9 - Class Baff Code = 70'


UPDATE	Org
SET		[OrgField9ID]	= 	COrg.[OrgFieldID]
FROM	Persons50 AS PM
		INNER JOIN camClasses AS C				ON	C.[EmployersID]		=	PM.[EmployersID]
												AND	C.[eeClassID]		=	PM.[eeClassID]
												AND	C.[EmployerKey]		= 	'70'
		INNER JOIN PersonOrgValue50 AS Org		ON	Org.[EmployersID]	=	PM.[EmployersID]
												AND	Org.[PersonsID]		=	PM.[PersonsID]
												AND	Org.[OrgField9ID] 	IS  NULL
		LEFT JOIN camOrgFieldsValues31 AS COrg	ON	COrg.[EmployersID]	=	Org.[EmployersID]
												AND	COrg.[OrgFieldLabel]	=	'plane.biz class'
												AND	COrg.[EmployerKey]	=	'1'
WHERE	PM.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'sp_Update_Mapper_Data_SDCC_H01', @varLogMsg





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
