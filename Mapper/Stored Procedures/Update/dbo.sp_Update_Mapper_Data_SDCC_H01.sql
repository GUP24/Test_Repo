CREATE PROCEDURE stage.sp_Update_Mapper_Data_SDCC_H01
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS

/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			08/30/2006	Created

History:	Thuy Bui			09/15/2006	TD #1382
											Bernard, Tony <$kfab>, 9/15/2006:  
											Please update interface for OrgField9 data mapping per ISD version 2006.09. Thanks!
										
			Richard W Collins	02/05/2007	TD #2119
											Additional OrgField9 data mapping logic per ISD 2007.01
											
			Richard W Collins	08/23/2007	TD #2460
											Added NY processing logic for Salary Updates for Rehires
											(New hires handled in Business rule)
											
			Richard W Collins	10/15/2007	TD #2564
											Updated OrgField9 logic for new classes
											
			Richard W Collins	12/31/2007	TD #2722 
											Corrected GetLoadLogID procedure to use correct version
											sp_dp_GetCurrentLoadLogID 
											
			Anthony Bowman		01/20/2009	TD #3230
											Removed Update Salary in NY Salary 1 and 2 with CY Salary 2
											for Rehires section per ISD 2009.1
											Removed TD #2119 OrgField9 data mappings since it's now in 
											sp_JobLogic_BAFF_Demo_Load_SDCC
Notes:			

Sample:

exec 	sp_Update_Mapper_Data_SDCC_H01 92, 915
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


DECLARE	@intTotalEmp	int
DECLARE	@intTotalTrmEmp	int

DECLARE @varMaxTermPct	varchar(255)

DECLARE @varLogMsg		varchar(200)
DECLARE @varUpdateNYSalaries		varchar(200)

DECLARE	@intLogLoadID	int
DECLARE	@intUpdateNYSalaries	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 92
	SET @intJobsID 				= 915
*/

/*************************************************************************
	Get Latest Load Log ID
*************************************************************************/

--TD #2722
EXEC sp_dp_GetCurrentLoadLogID  @intJobsID, @intLogLoadID OUTPUT



/*************************************************************************
	Get OE Flag from Job Registry
*************************************************************************/

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'UpdateNYSalaries', @varUpdateNYSalaries OUTPUT

SET @intUpdateNYSalaries = CAST(ISNULL(@varUpdateNYSalaries,'0') as int)


/******************************************************************
		If an employee’s eeClassID = 61 (Class 7 Ineligible) update all applicable fields with this interface 
		except the eeClassID. 
		
		Clay County will update these people manually via Campus when the need arises.
******************************************************************/
SET @varLogMsg = 'eeClassID = 61 (Class 7 Ineligible)'


UPDATE	PM
SET		[eeClassID]	= PC.[eeClassID]
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]		=	PM.[mapJobsID]
										AND	PC.[EmployersID]	=	PM.[EmployersID]
										AND	PC.[PersonsID]		=	ISNULL(PM.[CampusPersonsID], 0)
		INNER JOIN camClasses AS C		ON	C.[EmployersID]		=	PM.[EmployersID]
										AND	C.[eeClassID]		=	PM.[eeClassID]
										AND	C.[EmployerKey]		=	'45'				--	Class 7 Ineligible
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'sp_Update_Mapper_Data_SDCC_H01', @varLogMsg


/******************************************************************
	TD #2460 - Removed by TD #3230
	Update Salary in NY Salary 1 and 2 with CY Salary 2
	for Rehires
 ******************************************************************

IF(@intUpdateNYSalaries = 1)
BEGIN

SET @varLogMsg = 'Update NY Salaries - Insert into mapExecuteStatements'

INSERT	INTO mapExecuteStatements
		(
		[mapEmployersID],
		[mapJobsID],
		[mapServerAddressesID],
		[ProcessOrder],
		[GroupID],
		[SQL],
		[Completed]
		)
		(
		SELECT 	DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				J.[DestServerAddressID],                                         -- [mapServerAddressesID]
				-1,                                                 -- [ProcessOrder]
				NULL,                                                      -- [GroupID]
				'
				UPDATE	tn
				SET		[Salary1Value] = ' + CAST(Sal.[Salary2Value] AS varchar) + ',
						[Salary2Value] = ' + CAST(Sal.[Salary2Value] AS varchar) + ',
						[AuditLogonID] = -99
				FROM	NextYearSalaries AS tn
				WHERE	tn.[PersonsID] = '  + CAST(Sal.[CampusPersonsID] AS varchar) + '
				AND		tn.[EmployersID] = ' + CAST(@intEmployersID AS VARCHAR) 
				,                                                          -- [SQL]
				0                                                    -- [Completed]
		FROM 	Persons50 AS P
				INNER JOIN PersonsCampus 		AS PC
					ON	PC.[mapJobsID]			=	P.[mapJobsID]
					AND	PC.[SSN]				=	P.[SSN]
					AND	PC.[eePersonStatusID]	!=	14
				INNER JOIN PersonSalaryValue50 AS Sal	
					ON	Sal.[mapJobsID]			=	P.[mapJobsID]
					AND	Sal.[PersonsID]			=	P.[PersonsID]
				INNER JOIN mapJobs	AS J
					ON	J.[mapJobsID]			=	P.[mapJobsID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[eePersonStatusID] = 14
		)
		
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'sp_Update_Mapper_Data_SDCC_H01', @varLogMsg		

END
******************************************************************/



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
