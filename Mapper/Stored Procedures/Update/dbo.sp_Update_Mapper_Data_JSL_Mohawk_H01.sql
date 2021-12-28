CREATE PROCEDURE stage.sp_Update_Mapper_Data_JSL_Mohawk_H01
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS


/******************************************************************
Purpose :	This Proc will perform customized Demo load logic per the ISD for JSL - Mohawk

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala				08/13/2007

History:	Gopala				09/10/2007		Modified per TD #2373
								Added logic to exclude Phone and email update for current hires
								Removed logic to update Salary2Value per ISD 
								Error'd all persons with eePersonStatusID = 13 (Term'd w/ Severence)
							
			Richard W Collins	10/17/2007		Modified per TD #2373
								Added case #4 to TD #2373 (No class change, preserve Salary3 value)
								
			Gopala				01/11/2008		Modified TD #2803
								If hire date less than class date, set class date, location 
								date and address change date to hire date.

			Gopala				02/06/2008		Modified TD #2803
								Modified logic put on  01/11/2008

			Gopala				03/24/2008		Modified TD #2911
								Added OrgDate5 logic (Do not update Campus)

			Gopala				04/24/2008		Modified TD #2961
								Added OrgField2 and OrgField3 logic (Do not update Campus)
								
			Gopala				07/02/2008		Modified TD #3039
								Removed Class and Location Date Logic
								
			Richard W Collins	09/03/2008		Modified TD #3102
								Fixed logic from TD #2961
								
			Gopala				04/14/2009		Modified TD #3447
								Accept updates to OrgDate5
								Also allow updating persons who are EEPersonStatus=13
			Anthony Bowman		05/19/2009		Modified TD #3477
								Salary3 Value should be updated via interface unless
								ClassID = 'H'

Notes:		

Sample:

exec 	sp_Updatsp_Update_Mapper_Data_JSL_Mohawk_H01 105, 1087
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
	SET @intEmployersID 		= 105
	SET @intJobsID 				= 1087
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

/******************************************************************
	Updated 9/10/2007 TD #2373
	Salary2: Commented out logic per prior ISD 
*******************************************************************/

/******************************************************************
	Salary2: This salary will be copied from salary1 into salary2 from the M01 and then frozen.  
	This field will be insert only and not updated unless the following criteria is met:
	1)	Employee is a new hire.  If new hire, then salary1 will be coped to salary2 then frozen.
	2)	Employee class id changes from 'H' (hourly) to 'S'(salaried) or 'N' (non-exempt salaried).
	3)	Employee class id changes from 'S' (salaried) or 'N' (non-exempt salaried) to 'H' (hourly).
*******************************************************************/
/*
-- 	1)	Employee is a new hire.  If new hire, then salary1 will be coped to salary2 then frozen.
UPDATE	PSV
SET		PSV.[Salary2Value] = PSV.[Salary1Value]
FROM	PersonSalaryValue50 PSV
		LEFT JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 		= 	PSV.[CampusPersonsID]
WHERE	PSV.[mapJobsID] = @intJobsID
AND 	CP.[CampusPersonsID] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END

--	2)	Employee class id changes from 'H' (hourly) to 'S'(salaried) or 'N' (non-exempt salaried).
UPDATE	PSV
SET		PSV.[Salary2Value] = PSV.[Salary1Value]
FROM	PersonSalaryValue50 PSV
		INNER JOIN Persons50 AS P		ON 	PSV.[mapJobsID] = 	P.[mapJobsID]
			AND	PSV.[EmployersID]		= 	P.[EmployersID]
			AND	PSV.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
		INNER JOIN camClasses AS cC50	ON 	P.[mapEmployersID] 		= 	cC50.[EmployersID]
			AND	P.[eeClassID] 			= 	cC50.[eeClassID]
			AND	cC50.[EmployerKey]		IN	('S','N')
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 			= 	PSV.[CampusPersonsID]
		INNER JOIN camClasses AS cC	ON 	CP.[mapEmployersID] 	= 	cC.[EmployersID]
			AND	CP.[eeClassID] 			= 	cC.[eeClassID]
			AND	cC.[EmployerKey]		IN	('H')
WHERE	PSV.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END
	
--	3)	Employee class id changes from 'S' (salaried) or 'N' (non-exempt salaried) to 'H' (hourly).
UPDATE	PSV
SET		PSV.[Salary2Value] = PSV.[Salary1Value]
FROM	PersonSalaryValue50 PSV
		INNER JOIN Persons50 AS P		ON 	PSV.[mapJobsID] 				= 	P.[mapJobsID]
			AND	PSV.[EmployersID]		= 	P.[EmployersID]
			AND	PSV.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
		INNER JOIN camClasses AS cC50	ON 	P.[mapEmployersID] 		= 	cC50.[EmployersID]
			AND	P.[eeClassID] 			= 	cC50.[eeClassID]
			AND	cC50.[EmployerKey]		IN	('H')
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 			= 	PSV.[CampusPersonsID]
		INNER JOIN camClasses AS cC	ON 	CP.[mapEmployersID] 	= 	cC.[EmployersID]
			AND	CP.[eeClassID] 			= 	cC.[eeClassID]
			AND	cC.[EmployerKey]		IN	('S', 'N')
WHERE	PSV.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END
*/

/******************************************************************
Salary3: Salary2 will be copied to salary3 for classid = 'S' or 'N'.  If classid = 'H' 
then salary should be set to 20000.  This field will be insert only and not updated unless 
the following criteria is met:
1)	Employee is a new hire.  If new hire, above class rules apply then salary should be frozen.
2)	Employee class id changes from 'H' (hourly) to 'S'(salaried) or 'N' (non-exempt salaried).  
Salary2 will need to be copied to Salary3 then frozen.
3)	Employee class id changes from 'S' (salaried) or 'N' (non-exempt salaried) to 'H' (hourly). 
Salary3 will be set to 20000 then frozen. 
*******************************************************************/
/*********************************************************************************************
Above Logic changed Per TD# 3477.  Changed on 5/19/2009 by TAB:
Salary3 value will be updated unless classid = 'H' and then it should be 20000
**********************************************************************************************/
UPDATE	PSV
SET		PSV.[Salary3Value] = CASE WHEN cC.[EmployerKey] = 'H' THEN '20000' ELSE PSV.[Salary3Value] END
FROM	PersonSalaryValue50 PSV
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = PSV.[mapJobsID]
			AND	P.[PersonsID] = PSV.[PersonsID]
		INNER JOIN BAFFInEmployees EM
			ON	EM.[mapJobsID] = P.[mapJobsID]
			AND	EM.[SSN] 		= P.[SSN]
		INNER JOIN camClasses AS cC
			ON 	EM.[mapEmployersID] 	= 	cC.[EmployersID]
			AND	EM.[ClassID] 			= 	cC.[eeClassID]
		LEFT JOIN PersonsCampus AS CP	
			ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 		= 	PSV.[CampusPersonsID]
WHERE	PSV.[mapJobsID] = @intJobsID
--AND 	CP.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END
/********************************************************************************************************
Commented out by TAB: 05/19/2009 Per TD #3477

*********************************************************************************************************

-- 2)	Employee class id changes from 'H' (hourly) to 'S'(salaried) or 'N' (non-exempt salaried).  
-- Salary2 will need to be copied to Salary3 then frozen.
UPDATE	PSV
SET		PSV.[Salary3Value] = PSV.[Salary3Value]
FROM	PersonSalaryValue50 PSV
		INNER JOIN Persons50 AS P		ON 	PSV.[mapJobsID] 				= 	P.[mapJobsID]
			AND	PSV.[EmployersID]		= 	P.[EmployersID]
			AND	PSV.[PersonsID] 		= 	ISNULL(P.[PersonsID], 0)
		INNER JOIN camClasses AS cC50	ON 	P.[mapEmployersID] 		= 	cC50.[EmployersID]
			AND	P.[eeClassID] 			= 	cC50.[eeClassID]
			AND	cC50.[EmployerKey]		IN	('S','N')
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 			= 	PSV.[CampusPersonsID]
		INNER JOIN camClasses AS cC	ON 	CP.[mapEmployersID] 	= 	cC.[EmployersID]
			AND	CP.[eeClassID] 			= 	cC.[eeClassID]
			AND	cC.[EmployerKey]		IN	('H')
WHERE	PSV.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END
	
-- 3)	Employee class id changes from 'S' (salaried) or 'N' (non-exempt salaried) to 'H' (hourly). 
-- Salary3 will be set to 20000 then frozen. 
UPDATE	PSV
SET		PSV.[Salary3Value] = '20000'
FROM	PersonSalaryValue50 PSV
		INNER JOIN Persons50 AS P		ON 	PSV.[mapJobsID] 				= 	P.[mapJobsID]
			AND	PSV.[EmployersID]		= 	P.[EmployersID]
			AND	PSV.[PersonsID] 		= 	ISNULL(P.[PersonsID], 0)
		INNER JOIN camClasses AS cC50	ON 	P.[mapEmployersID] 		= 	cC50.[EmployersID]
			AND	P.[eeClassID] 			= 	cC50.[eeClassID]
			AND	cC50.[EmployerKey]		IN	('H')
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 			= 	PSV.[CampusPersonsID]
		INNER JOIN camClasses AS cC	ON 	CP.[mapEmployersID] 	= 	cC.[EmployersID]
			AND	CP.[eeClassID] 			= 	cC.[eeClassID
			AND	cC.[EmployerKey]		IN	('S', 'N')
WHERE	PSV.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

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

*****************************************************************************************************************/

/******************************************************************
		TD #2911 - Do not update OrgDate5 in Campus. Logic added
		here because it didn't work in MCC:Field Relations.

		TD #3447 - Accept updates to OrgDate5
*******************************************************************/
/* TD #3447
UPDATE	P
SET		[OrgDate5] 	= 	
				CASE 
					WHEN P.[CampusPersonsID] IS NULL THEN NULL
					WHEN P.[CampusPersonsID] IS NOT NULL THEN CP.[OrgDate5]
				END
FROM	PersonOrgDateValue50 AS P
		LEFT JOIN PersonOrgDateValueCampus AS CP			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
															AND	CP.[EmployersID] 		= 	P.[EmployersID]
															AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
WHERE	P.[mapJobsID] 					=	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 13

		GOTO ERRORHANDLER
	END	
*/

/******************************************************************
		TD #2961 - Do not update OrgField2 and OrgField3 in Campus. 
		Logic added here because it didn't work in MCC:Field Relations.
		
		TD #3102 - Fixed logic from TD #2961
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
		Org field 9 update:  
******************************************************************/
/*
UPDATE	Org
SET
		[OrgField9ID]	= 
			CASE 
				WHEN cPC.[EmployerKey] = '70' AND 
						P.[State] IN ( 'AK', 'AZ', 'AR', 'CO', 'CT', 'DE', 'DC', 'GA', 
										'HI', 'ID', 'IL', 'IN', 'IA', 'KS', 'KY', 'LA', 
										'ME', 'MD', 'MA', 'MN', 'MS', 'MO', 'MT', 'NE', 
										'NV', 'NH', 'NJ', 'NM', 'ND', 'OH', 'OK', 'OR', 
										'PA', 'RI', 'SD', 'TN', 'UT', 'VT', 'WA', 'WV', 
										'WI', 'WY') THEN '0'
				WHEN cPC.[EmployerKey] = '70' AND 
						P.[State] IN ( 'AL', 'CA', 'FL', 'MI', 'NC', 'SC', 'TX', 'VA') THEN '1'
				WHEN cPC.[EmployerKey] = '30' AND 
						P.[State] IN ( 'AL', 'CA', 'FL', 'MI', 'NC', 'SC', 'TX', 'VA') THEN '2'
				WHEN cPC.[EmployerKey] = '70' AND 
						P.[State] IN ( 'NY') THEN '3'
				WHEN cPC.[EmployerKey] = '30' AND 
						P.[State] IN ( 'NY') THEN '4'
				WHEN cPC.[EmployerKey] = '50' AND 
						P.[State] IN ( 'AL', 'CA', 'FL', 'MI', 'NC', 'SC', 'TX', 'VA') THEN '5'
				WHEN cPC.[EmployerKey] = '30' AND 
						P.[State] IN ( 'AK', 'AZ', 'AR', 'CO', 'CT', 'DE', 'DC', 'GA', 
										'HI', 'ID', 'IL', 'IN', 'IA', 'KS', 'KY', 'LA', 
										'ME', 'MD', 'MA', 'MN', 'MS', 'MO', 'MT', 'NE', 
										'NV', 'NH', 'NJ', 'NM', 'ND', 'OH', 'OK', 'OR', 
										'PA', 'RI', 'SD', 'TN', 'UT', 'VT', 'WA', 'WV', 
										'WI', 'WY') THEN '7'
				WHEN cPC.[EmployerKey] = '50' AND 
						P.[State] IN ( 'AK', 'AZ', 'AR', 'CO', 'CT', 'DE', 'DC', 'GA', 
										'HI', 'ID', 'IL', 'IN', 'IA', 'KS', 'KY', 'LA', 
										'ME', 'MD', 'MA', 'MN', 'MS', 'MO', 'MT', 'NE', 
										'NV', 'NH', 'NJ', 'NM', 'ND', 'OH', 'OK', 'OR', 
										'PA', 'RI', 'SD', 'TN', 'UT', 'VT', 'WA', 'WV', 
										'WI', 'WY') THEN '8'
				ELSE '99'
			END

	FROM	PersonOrgValue50 AS Org
		INNER JOIN Persons50 AS P 				ON	Org.[EmployersID]	=	P.[EmployersID]
												AND	Org.[PersonsID]		=	P.[CampusPersonsID]
		INNER JOIN camPayCycle AS cPC			ON	P.[EmployersID]		=	cPC.[EmployersID]
												AND	p.[PayCycleID]		= 	cPC.[PayCycleID]
	WHERE	Org.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END
*/
/******************************************************************
Mark all records with eePersonStatusID = 13 as processed.
TD #3447 - Also allow updating persons who are EEPersonStatus=13
*******************************************************************/
/*
UPDATE	P
SET		[ChangeFlag] 	= 	'P'
FROM	Persons50 AS P
		INNER JOIN PersonsCampus PC
			ON P.SSN = PC.SSN
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		PC.[eePersonStatusID]	= '13'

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
	
*/
	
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
			WHEN 5 THEN 'Error There was a Problem Updating Salary2 for S, N'
			WHEN 6 THEN 'Error There was a Problem Updating Salary2 for H'
			WHEN 7 THEN 'Error There was a Problem Updating Salary3 for New Hires'
			WHEN 8 THEN 'Error There was a Problem Updating Salary3 for S, N'
			WHEN 9 THEN 'Error There was a Problem Updating Salary3 for H'
			WHEN 10 THEN 'Error There was a Problem Updating eePersonStatusID'
			WHEN 11 THEN 'Error There was a Problem Updating OrgField9ID'
			WHEN 12 THEN 'Error There was a Problem Updating AddressChangeDate with HireDate'
			WHEN 13 THEN 'Error There was a Problem Updating OrgDate5'
			WHEN 14 THEN 'Error There was a Problem Updating OrgFields'
		
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
