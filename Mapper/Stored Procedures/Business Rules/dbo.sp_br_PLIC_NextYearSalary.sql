   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_PLIC_NextYearSalary]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_PLIC_NextYearSalary]
GO



CREATE PROCEDURE [dbo].[sp_br_PLIC_NextYearSalary]
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@strSalary1Value	as varchar(50),
								@strSalary2Value	as varchar(50),
								@strSalary3Value	as varchar(50),
								@strSalary4Value	as varchar(50),
								@strSalary5Value	as varchar(50),
								@strSalary6Value	as varchar(50),
								@strSalary7Value	as varchar(50)
								)

AS


/******************************************************************
Purpose :	This Proc will move PLIC Current Year Salary information (PersonSalaryValue) into 
			Next Year Salary table (NextYearSalaries).

Inputs  :   intEmployersID	- Employer ID
			intJobsID		- Job ID
		
Returns :   None

Authors	:	Hung Bui	09/13/2002

History:	Hung Bui	09/13/2002		Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 49
SET @intJobsID		= 12

EXEC	sp_br_PLIC_NextYearSalary @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@intDirection	int				-- 1 == IN, 2 == OUT

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcSQL			varchar(4000)
DECLARE @varLSPrefix	varchar(255)


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
	

IF @varLSPrefix = Null
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
	
	
--PRINT (@vcSQL)
EXEC (@vcSQL)

-- Inser new records into Next Year Salary table
SET @vcSQL = 
	'
	INSERT 	INTO ' + @varLSPrefix + 'NextYearSalaries
			(
			[PersonsID],
			[PayCycleID],
			[Salary1Value],
			[Salary2Value],
			[Salary3Value],
			[Salary4Value],
			[Salary5Value],
			[Salary6Value],
			[Salary7Value],
			[EmployerKey],
			[DataChangeDate],
			[AuditLogonID] 
			)
	
	SELECT	PSV.[PersonsID],
			P.[PayCycleID],
			PSV.[' + @strSalary1Value + '],
			PSV.[' + @strSalary2Value + '],
			PSV.[' + @strSalary3Value + '],
			PSV.[' + @strSalary4Value + '],
			PSV.[' + @strSalary5Value + '],
			PSV.[' + @strSalary6Value + '],
			PSV.[' + @strSalary7Value + '],
			PSV.[EmployerKey],
			GETDATE(),
			-99 

	FROM	' + @varLSPrefix + 'PersonSalaryValue AS PSV
			INNER JOIN Persons AS P
				ON P.PersonsID = PSV.PersonsID
			INNER JOIN Employers AS E
				ON E.EmployersID = P.EmployersID

	WHERE	E.EmployerKey = ' + CAST(@intEmployersID AS varchar) + '
	AND		PSV.PersonsID NOT IN
	(
	SELECT	NYS.PersonsID
	FROM	' + @varLSPrefix + 'NextYearSalaries AS NYS
			INNER JOIN Persons AS P
				ON P.PersonsID = NYS.PersonsID
			INNER JOIN Employers AS E
				ON E.EmployersID = P.EmployersID
	WHERE	E.EmployerKey = ' + CAST(@intEmployersID AS varchar) + '
	)
	'

PRINT @vcSQL
EXEC(@vcSQL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


-- Inser new records into Next Year Salary table
SET @vcSQL = 
	'
	UPDATE 	NYS
	SET		[Salary1Value] = PSV.[Salary1Value],
			PSV.[DataChangeDate] =	GETDATE(),
			[AuditLogonID] = -99

	FROM	' + @varLSPrefix + 'PersonSalaryValue AS PSV
			INNER JOIN Persons AS P
				ON P.PersonsID = PSV.PersonsID
			INNER JOIN Employers AS E
				ON E.EmployersID = P.EmployersID
			INNER JOIN ' + @varLSPrefix + 'NextYearSalaries AS NYS
				ON NYS.PersonsID = PSV.PersonsID

	WHERE	E.EmployerKey = ' + CAST(@intEmployersID AS varchar) + '
	'

PRINT @vcSQL
EXEC(@vcSQL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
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
			WHEN 1 THEN 'Link Server information is empty.'
			WHEN 2 THEN 'Error inserting records into NextYearSalaries.'
			WHEN 3 THEN 'Error updating records in NextYearSalaries.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

