CREATE PROCEDURE stage.sp_Update_Mapper_Data_JSL_DalTile_H01
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS


/******************************************************************
Purpose :	This Proc will perform customized Demo load logic per the ISD for JSL - Dal Tile

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala				01/22/2008

History:	Richard W Collins	08/26/2008		Modified TD #3039
								Removed Class and Location Date Logic

			Richard W Collins	09/03/2008		Modified TD #3102
								OrgField 2 and 3 Insert only logic

			Bobby Viall			03/20/2009		Modified TD #3435
								Removed HireDate > ClassDate logic
								LocationChangeDate & ClassDate logic already removed per TD #3039 (see above)
								eePersonStatusID = 13 logic already removed 
								
			Anthony Bowman		05/12/2009		Modified TD #3478
								Update Salary3 when ClassID !='3','4','6','7','9','16','98'    
								
			Gopala				08/10/2009		Modified TD #3551
								Modified query to use only BAFFInEmployee records that are not in error
								
			Anthony Bowman		02/25/2011	Added logic to add Initial User Name	
Notes:		

Sample:

exec 	sp_Update_Mapper_Data_JSL_DalTile_H01 111, 1170
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @intmapErrorCodesID		int
DECLARE @cErrorTypeDflt			char(1)
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 111
	SET @intJobsID 				= 1170
*/

/******************************************************************
		Insert address only for new hires
		(update address from campus if existing employees)
*******************************************************************/
/* Added in MCC: FieldRelations
UPDATE	P
SET		
	[Address] 				= 	CP.[Address],
	[Address2] 				= 	CP.[Address2],
	[City] 					= 	CP.[City],
	[State] 				= 	CP.[State],
	[Zip] 					= 	CP.[Zip],
	[AddressChangeDate] 	= 	CP.[AddressChangeDate],
	[HomePhone]				=	CP.[HomePhone],
	[WorkPhone]				=	CP.[WorkPhone],
	[CellularPhone]			=	CP.[CellularPhone],
	[Fax]					=	CP.[Fax],
	[Email]					=	CP.[Email]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
												AND	CP.[EmployersID] 	= 	P.[EmployersID]
												AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[Zip]			=	P.[Zip]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]		=	P.[mapJobsID]
												AND	AE.[SSN]			=	P.[SSN]
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
*/
/******************************************************************
		If the ClassDate is not on the file and there is a class change
		then update the ClassDate field with the FileLoadDate.
*******************************************************************/
/* TD # 3039 - Removed logic
UPDATE	P
SET		[ClassDate] 	= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 				= 	P.[mapJobsID]
												AND	CP.[EmployersID]			= 	P.[EmployersID]
												AND	CP.[PersonsID] 				= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[eeClassID] 				!=	P.[eeClassID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]				=	P.[mapJobsID]
												AND	AE.[SSN]					=	P.[SSN]
												AND	AE.[ClassDate] 				IS	NULL
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[CampusPersonsID]		IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END
*/
/******************************************************************
		If the LocationChangeDate is not on the file and there is a location change
		then update the LocationChangeDate field with the FileLoadDate.
*******************************************************************/
/* TD # 3039 - Removed logic
UPDATE	P
SET		[LocationChangeDate] 	= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
												AND	CP.[EmployersID] 		= 	P.[EmployersID]
												AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[EmployersLocationID] !=	P.[EmployersLocationID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]			=	P.[mapJobsID]
												AND	AE.[SSN]				=	P.[SSN]
												AND	AE.[LocationChangeDate]	IS NULL
WHERE	P.[mapJobsID] 					=	@intJobsID
AND		P.[CampusPersonsID]				IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END	

*/
/******************************************************************
		TD #2803
		The address change date shall be set to the hire date 
		for all new hires on the H01.
*******************************************************************/

UPDATE	P
SET		[AddressChangeDate] 	= 	P.[HireDate]
FROM	Persons50 AS P
		LEFT JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
												AND	CP.[EmployersID] 		= 	P.[EmployersID]
												AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]			=	P.[mapJobsID]
												AND	AE.[SSN]				=	P.[SSN]
WHERE	P.[mapJobsID] 					=	@intJobsID
AND		P.[CampusPersonsID]				IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

		GOTO ERRORHANDLER
	END	

/******************************************************************
		TD #2803
		If hire date greater than class date, set class date, location 
		date and address change date to hire date.
*******************************************************************/
/* TD # 3435 - Removed logic
UPDATE	P
SET		[LocationChangeDate] 	= 	P.[HireDate],
		[ClassDate]				=	P.[HireDate],
		[AddressChangeDate]		=	P.[HireDate]
FROM	Persons50 AS P
WHERE	P.[mapJobsID] 					=	@intJobsID
AND		(CAST(P.[HireDate] AS DATETIME)	>	CAST(P.[ClassDate] AS DATETIME))

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

		GOTO ERRORHANDLER
	END	

*/
/******************************************************************
Salary3: Salary2 will be copied to salary3 for classid = '1','2','5','8','10','11','12'.  
If classid = '3','4','6','9' then salary should be set to 20000.  This field will be insert 
only and not updated unless the following criteria is met:
1)	Employee is a new hire.  If new hire, above class rules apply then salary should be frozen.
2)	Employee class id changes from 3,4,6,9 to 1,2,5,8,10,11,12
Salary2 will need to be copied to Salary3 then frozen.
3)	Employee class id changes from 1,2,5,8,10,11,12 to 3,4,6,9. 
Salary3 will be set to 20000 then frozen. 
*******************************************************************/
-- 	1)	Employee is a new hire.  If new hire, above class rules apply then salary should be frozen.
/**************************************************************************************************
*         TD #3478 - TAB - Update Salary3 when ClassID !='3','4','6','7','9','16','98'                          *
***************************************************************************************************/
UPDATE	PSV
SET		PSV.[Salary3Value] = 
			CASE WHEN cC.[EmployerKey]  NOT IN	('3','4','6','7','9','16','98') THEN PSV.[Salary3Value] 
			ELSE '20000' 
			END
FROM	PersonSalaryValue50 PSV
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = PSV.[mapJobsID]
			AND	P.[PersonsID] = PSV.[PersonsID]
		INNER JOIN BAFFInEmployees EM
			ON	EM.[mapJobsID] = P.[mapJobsID]
			AND	EM.[SSN] 		= P.[SSN]
			-- TD #3551
			AND EM.[ErrorFlag]	IS NULL
		INNER JOIN camClasses AS cC
			ON 	EM.[mapEmployersID] 	= 	cC.[EmployersID]
			AND	EM.[ClassID] 			= 	cC.[eeClassID]
		LEFT JOIN PersonsCampus AS CP	
			ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 		= 	PSV.[CampusPersonsID]
WHERE	PSV.[mapJobsID] = @intJobsID
AND 	CP.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END
/*
-- 2)	Employee class id changes 
--      Salary2 will need to be copied to Salary3 then frozen.
UPDATE	PSV
SET		PSV.[Salary3Value] = PSV.[Salary2Value] 
FROM	PersonSalaryValue50 PSV
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = PSV.[mapJobsID]
			AND	P.[PersonsID] = PSV.[PersonsID]
		INNER JOIN BAFFInEmployees EM
			ON	EM.[mapJobsID] = P.[mapJobsID]
			AND	EM.[SSN] 		= P.[SSN]
		INNER JOIN camClasses AS cC50
			ON 	EM.[mapEmployersID] 	= 	cC50.[EmployersID]
			AND	EM.[ClassID] 			= 	cC50.[eeClassID]
			AND	cC50.[EmployerKey]		IN	('1','2','5','8','10','11','12')
		INNER JOIN PersonsCampus AS CP	
			ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID]	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 		= 	PSV.[CampusPersonsID]
		INNER JOIN camClasses AS cC	ON 	CP.[mapEmployersID] 	= 	cC.[EmployersID]
			AND	CP.[eeClassID] 			= 	cC.[eeClassID]
			AND	cC.[EmployerKey]		IN	('3','4','6','9')
WHERE	PSV.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


-- 3)	Employee class id changes from 1,2,5,8,10,11,12 to 3,4,6,9
-- Salary3 will be set to 20000 then frozen. 
UPDATE	PSV
SET		PSV.[Salary3Value] = '20000'
FROM	PersonSalaryValue50 PSV
		INNER JOIN Persons50 AS P		ON 	PSV.[mapJobsID] 				= 	P.[mapJobsID]
			AND	PSV.[EmployersID]		= 	P.[EmployersID]
			AND	PSV.[PersonsID] 		= 	ISNULL(P.[PersonsID], 0)
		INNER JOIN camClasses AS cC50	ON 	P.[mapEmployersID] 		= 	cC50.[EmployersID]
			AND	P.[eeClassID] 			= 	cC50.[eeClassID]
			AND	cC50.[EmployerKey]		IN	('3','4','6','9')
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 			= 	PSV.[CampusPersonsID]
		INNER JOIN camClasses AS cC	ON 	CP.[mapEmployersID] 	= 	cC.[EmployersID]
			AND	CP.[eeClassID] 			= 	cC.[eeClassID]
			AND	cC.[EmployerKey]		IN	('1','2','5','8','10','11','12')
WHERE	PSV.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END

-- TD #2373 Update on 10/17/2007 by RWC
-- 4) Employee did not change and class and Salary3Value is null or zero
-- 	  so update Salary3 to the Campus value for Salary3 to keep it frozen
UPDATE	PSV
SET		PSV.[Salary3Value] = PSVC.[Salary3Value]
FROM	PersonSalaryValue50 PSV
		INNER JOIN PersonsCampus AS CP	
			ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 			= 	PSV.[CampusPersonsID]
		INNER JOIN PersonSalaryValueCampus PSVC
			ON PSVC.[mapJobsID] 		= 	CP.[mapJobsID]
			AND PSVC.[PersonsID]		=	CP.[PersonsID]
WHERE	PSV.[mapJobsID] = @intJobsID
AND		ISNULL(PSV.[Salary3Value],0) = 0

*/

/******************************************************************
		TD #3102 - Do not update OrgField2 and OrgField3 in Campus. 
		Logic added here because it didn't work in MCC:Field Relations.
*******************************************************************/
-- INSERT RECORDS ALREADY LOADED TO CAMPUS FOR ORGFIELD2 or 3
UPDATE	P
SET		[OrgField2ID] 	= 	P.[OrgField2ID],
		[OrgField3ID] 	= 	P.[OrgField3ID]
FROM	PersonOrgValue50 AS P
		LEFT JOIN PersonOrgValueCampus AS CP			
			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
			AND	CP.[EmployersID] 		= 	P.[EmployersID]
			AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
WHERE	P.[mapJobsID] 					=	@intJobsID
AND		CP.[PersonsID] IS NULL

-- DO NOT UPDATE RECORDS ALREADY LOADED TO CAMPUS FOR ORGFIELD2 or 3
UPDATE	P
SET		[OrgField2ID] 	= 	CP.[OrgField2ID],
		[OrgField3ID] 	= 	CP.[OrgField3ID]
FROM	PersonOrgValue50 AS P
		INNER JOIN PersonOrgValueCampus AS CP	
			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
			AND	CP.[EmployersID] 		= 	P.[EmployersID]
			AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
WHERE	P.[mapJobsID] 					=	@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 14

		GOTO ERRORHANDLER
	END	

/******************************************************************
Mark all records with eePersonStatusID = 13 as processed.
*******************************************************************/
UPDATE	P
SET		[ChangeFlag] 	= 	'P'
FROM	Persons50 AS P
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[eePersonStatusID]	= '13'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END
	
UPDATE	PSV
SET		[ChangeFlag] 	= 	'P'
FROM	PersonSalaryValue50 PSV
		INNER JOIN Persons50 AS P		ON 	PSV.[mapJobsID] 				= 	P.[mapJobsID]
			AND	PSV.[EmployersID]		= 	P.[EmployersID]
			AND	PSV.[PersonsID] 		= 	ISNULL(P.[PersonsID], 0)
WHERE	PSV.[mapJobsID] = @intJobsID
AND		P.[eePersonStatusID]	= '13'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END
	
UPDATE	PSV
SET		[ChangeFlag] 	= 	'P'
FROM	PersonInfoValue50 PSV
		INNER JOIN Persons50 AS P		ON 	PSV.[mapJobsID] 				= 	P.[mapJobsID]
			AND	PSV.[EmployersID]		= 	P.[EmployersID]
			AND	PSV.[PersonsID] 		= 	ISNULL(P.[PersonsID], 0)
WHERE	PSV.[mapJobsID] = @intJobsID
AND		P.[eePersonStatusID]	= '13'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END

UPDATE	PSV
SET		[ChangeFlag] 	= 	'P'
FROM	PersonOrgValue50 PSV
		INNER JOIN Persons50 AS P		ON 	PSV.[mapJobsID] 				= 	P.[mapJobsID]
			AND	PSV.[EmployersID]		= 	P.[EmployersID]
			AND	PSV.[PersonsID] 		= 	ISNULL(P.[PersonsID], 0)
WHERE	PSV.[mapJobsID] = @intJobsID
AND		P.[eePersonStatusID]	= '13'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END
	
UPDATE	PSV
SET		[ChangeFlag] 	= 	'P'
FROM	PersonOrgDateValue50 PSV
		INNER JOIN Persons50 AS P		ON 	PSV.[mapJobsID] 				= 	P.[mapJobsID]
			AND	PSV.[EmployersID]		= 	P.[EmployersID]
			AND	PSV.[PersonsID] 		= 	ISNULL(P.[PersonsID], 0)
WHERE	PSV.[mapJobsID] = @intJobsID
AND		P.[eePersonStatusID]	= '13'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END

/******************************************************************                  
  Set InitialUserName                
*******************************************************************/      
UPDATE P  
SET InitialUserName = P.UserName  
FROM Persons50 P  
WHERE P.UserName IS NOT NULL AND P.InitialUserName IS NULL 

	
RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating AddressChangeDate with Campus AddressChangeDate'
			WHEN 2 THEN 'Error There was a Problem Updating ClassDate with FileLoadDate'
			WHEN 3 THEN 'Error There was a Problem Updating LocationChangeDate with Campus LocationChangeDate'
			WHEN 4 THEN 'Error There was a Problem Updating Salary2 for New Hires'
			WHEN 5 THEN 'Error There was a Problem Updating Salary3 for New Hires'
			WHEN 6 THEN 'Error There was a Problem Updating Salary3 with Salary2'
			WHEN 7 THEN 'Error There was a Problem Updating Salary3 for ClassID Change'
			WHEN 8 THEN 'Error There was a Problem Updating Salary3 for S, N'
			WHEN 9 THEN 'Error There was a Problem Updating Salary3 for H'
			WHEN 10 THEN 'Error There was a Problem Updating eePersonStatusID'
			WHEN 11 THEN 'Error There was a Problem Updating OrgField9ID'
			WHEN 12 THEN 'Error There was a Problem Updating AddressChangeDate with HireDate'
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
