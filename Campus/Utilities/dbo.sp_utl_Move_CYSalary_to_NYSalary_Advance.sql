   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_utl_Move_CYSalary_to_NYSalary_Advance]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_utl_Move_CYSalary_to_NYSalary_Advance]
GO



CREATE PROCEDURE [dbo].[sp_utl_Move_CYSalary_to_NYSalary_Advance]
								(
								@intEmployersID 		as int, 
								@strSalary1ColName		as varchar(50),
								@strSalary2ColName		as varchar(50),
								@strSalary3ColName		as varchar(50),
								@strSalary4ColName		as varchar(50),
								@strSalary5ColName		as varchar(50),
								@strSalary6ColName		as varchar(50),
								@strSalary7ColName		as varchar(50),
								@intUpdateNySalaries	as int = 0,
								@intUpdateSal1 			as int = 0,
								@intUpdateSal2 			as int = 0,
								@intUpdateSal3 			as int = 0,
								@intUpdateSal4 			as int = 0,
								@intUpdateSal5 			as int = 0,
								@intUpdateSal6 			as int = 0,
								@intUpdateSal7 			as int = 0
								)

AS


/******************************************************************
Purpose :	This Proc will move PLIC Current Year Salary information (PersonSalaryValue) into 
			Next Year Salary table (NextYearSalaries).

Inputs  :   intEmployersID	- Employer ID
		
Returns :   None

Authors	:	Hung Bui	09/13/2002

History:	Hung Bui	09/13/2002		Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@strSalary1ColName	as varchar(50)
DECLARE	@strSalary2ColName	as varchar(50)
DECLARE	@strSalary3ColName	as varchar(50)
DECLARE	@strSalary4ColName	as varchar(50)
DECLARE	@strSalary5ColName	as varchar(50)
DECLARE	@strSalary6ColName	as varchar(50)
DECLARE	@strSalary7ColName	as varchar(50)
DECLARE	@intUpdateNySalaries	as int
DECLARE	@intUpdateSal1 			as int
DECLARE	@intUpdateSal2 			as int
DECLARE	@intUpdateSal3 			as int
DECLARE	@intUpdateSal4 			as int
DECLARE	@intUpdateSal5 			as int
DECLARE	@intUpdateSal6 			as int
DECLARE	@intUpdateSal7 			as int

SET @intEmployersID	= 49
SET	@strSalary1ColName	= 'Salary1Value'
SET	@strSalary2ColName	= 'Salary2Value'
SET	@strSalary3ColName	= 'Salary3Value'
SET	@strSalary4ColName	= 'Salary4Value'
SET	@strSalary5ColName	= 'Salary5Value'
SET	@strSalary6ColName	= 'Salary6Value'
SET	@strSalary7ColName	= 'Salary7Value'
SET	@intUpdateNySalaries = 0
SET	@intUpdateSal1 		= 0
SET	@intUpdateSal2 		= 0
SET	@intUpdateSal3 		= 0
SET	@intUpdateSal4 		= 0
SET	@intUpdateSal5 		= 0
SET	@intUpdateSal6 		= 0
SET	@intUpdateSal7 		= 0

EXEC	sp_utl_Move_CYSalary_to_NYSalary_Advance 	
			@intEmployersID, 
			@strSalary1ColName, 
			@strSalary2ColName, 
			@strSalary3ColName, 
			@strSalary4ColName, 
			@strSalary5ColName, 
			@strSalary6ColName, 
			@strSalary7ColName, 
			@intUpdateNySalaries,
			@intUpdateSal1,
			@intUpdateSal2,
			@intUpdateSal3,
			@intUpdateSal4,
			@intUpdateSal5,
			@intUpdateSal6,
			@intUpdateSal7
*******************************************************************/

DECLARE	@intError		int
DECLARE	@intDirection	int				-- 1 == IN, 2 == OUT

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcSQL			varchar(4000)

DECLARE	@vcSET			varchar(1000)
DECLARE	@vcWHERE		varchar(1000)


/*
DECLARE	@intEmployersID	int
DECLARE	@strSalary1ColName	as varchar(50)
DECLARE	@strSalary2ColName	as varchar(50)
DECLARE	@strSalary3ColName	as varchar(50)
DECLARE	@strSalary4ColName	as varchar(50)
DECLARE	@strSalary5ColName	as varchar(50)
DECLARE	@strSalary6ColName	as varchar(50)
DECLARE	@strSalary7ColName	as varchar(50)
DECLARE @intUpdateNySalaries as int
DECLARE @intUpdateSal1 		as int
DECLARE @intUpdateSal2 		as int
DECLARE @intUpdateSal3 		as int
DECLARE @intUpdateSal4 		as int
DECLARE @intUpdateSal5 		as int
DECLARE @intUpdateSal6 		as int
DECLARE @intUpdateSal7 		as int

SET @intEmployersID	= 49
SET	@strSalary1ColName	= 'Salary1Value'
SET	@strSalary2ColName	= 'Salary2Value'
SET	@strSalary3ColName	= 'Salary3Value'
SET	@strSalary4ColName	= 'Salary4Value'
SET	@strSalary5ColName	= 'Salary5Value'
SET	@strSalary6ColName	= 'Salary6Value'
SET	@strSalary7ColName	= 'Salary7Value'
SET	@intUpdateNySalaries = 1
SET @intUpdateSal1 		= 1
SET @intUpdateSal2 		= 1
SET @intUpdateSal3 		= 1
SET @intUpdateSal4 		= 1
SET @intUpdateSal5 		= 1
SET @intUpdateSal6 		= 1
SET @intUpdateSal7 		= 1

EXEC	sp_utl_Move_CYSalary_to_NYSalary_Advance 	
			@intEmployersID, 
			@strSalary1ColName, 
			@strSalary2ColName, 
			@strSalary3ColName, 
			@strSalary4ColName, 
			@strSalary5ColName, 
			@strSalary6ColName, 
			@strSalary7ColName, 
			@intUpdateNySalaries,
			@intUpdateSal1,
			@intUpdateSal2,
			@intUpdateSal3,
			@intUpdateSal4,
			@intUpdateSal5,
			@intUpdateSal6,
			@intUpdateSal7
*/


IF @intUpdateNySalaries = 1
	BEGIN
		-- Inser new records into Next Year Salary table
		SET @vcSQL = 
			'
			INSERT 	INTO NextYearSalaries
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
					NYPay.[PayCycleID],
					PSV.[' + @strSalary1ColName + '],
					PSV.[' + @strSalary2ColName + '],
					PSV.[' + @strSalary3ColName + '],
					PSV.[' + @strSalary4ColName + '],
					PSV.[' + @strSalary5ColName + '],
					PSV.[' + @strSalary6ColName + '],
					PSV.[' + @strSalary7ColName + '],
					PSV.[EmployerKey],
					GETDATE(),
					-99 

			FROM	PersonSalaryValue AS PSV
					INNER JOIN Persons AS P
						ON P.PersonsID = PSV.PersonsID
					INNER JOIN Employers AS E
						ON E.EmployersID = P.EmployersID
					INNER JOIN PayCycle AS Pay
						ON Pay.EmployersID = P.EmployersID
						AND Pay.PayCycleID = P.PayCycleID
					INNER JOIN NextYearPayCycle AS NYPay
						ON NYPay.EmployerKey = Pay.EmployerKey
						AND NYPay.EmployersID = Pay.EmployersID
					LEFT JOIN NextYearSalaries AS NYS
						ON NYS.PersonsID = PSV.PersonsID

			WHERE	E.EmployerKey = ''' + CAST(@intEmployersID AS varchar) + '''
			AND		NYS.PersonsID IS NULL
			'

		-- PRINT @vcSQL
		EXEC(@vcSQL)

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 2

				GOTO ERRORHANDLER
			END
	END
	

SET @vcSET = ''
SET @vcWHERE = ''

IF @intUpdateSal1 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary1Value] = PSV.[Salary' + CAST(@intUpdateSal1 AS varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(NYS.[Salary1Value] != PSV.[Salary' + CAST(@intUpdateSal1 AS varchar) + 'Value])'
	END
	
IF @intUpdateSal2 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary2Value] = PSV.[Salary' + CAST(@intUpdateSal2 AS varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(NYS.[Salary2Value] != PSV.[Salary' + CAST(@intUpdateSal2 AS varchar) + 'Value])'
	END
	
IF @intUpdateSal3 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary3Value] = PSV.[Salary' + CAST(@intUpdateSal3 AS varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(NYS.[Salary3Value] != PSV.[Salary' + CAST(@intUpdateSal3 AS varchar) + 'Value])'
	END
	
IF @intUpdateSal4 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary4Value] = PSV.[Salary' + CAST(@intUpdateSal4 AS varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(NYS.[Salary4Value] != PSV.[Salary' + CAST(@intUpdateSal4 AS varchar) + 'Value])'
	END
	
IF @intUpdateSal5 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary5Value] = PSV.[Salary' + CAST(@intUpdateSal5 AS varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(NYS.[Salary5Value] != PSV.[Salary' + CAST(@intUpdateSal5 AS varchar) + 'Value])'
	END
	
IF @intUpdateSal6 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary6Value] = PSV.[Salary' + CAST(@intUpdateSal6 AS varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(NYS.[Salary6Value] != PSV.[Salary' + CAST(@intUpdateSal6 AS varchar) + 'Value])'
	END
	
IF @intUpdateSal7 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary7Value] = PSV.[Salary' + CAST(@intUpdateSal7 AS varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(NYS.[Salary7Value] != PSV.[Salary' + CAST(@intUpdateSal7 AS varchar) + 'Value])'
	END
	

IF LEN(@vcSET) > 0
	BEGIN
		SET @vcSQL = 
			'
			UPDATE 	NYS
			SET		' + @vcSET + '
					[DataChangeDate] =	GETDATE(),
					[AuditLogonID] = -99

			FROM	PersonSalaryValue AS PSV
					INNER JOIN Persons AS P
						ON P.PersonsID = PSV.PersonsID
					INNER JOIN Employers AS E
						ON E.EmployersID = P.EmployersID
					INNER JOIN NextYearSalaries AS NYS
						ON NYS.PersonsID = PSV.PersonsID

			WHERE	E.EmployerKey = ''' + CAST(@intEmployersID AS varchar) + '''
			AND		(' + @vcWHERE + ')'

		-- PRINT @vcSQL
		EXEC(@vcSQL)

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 3

				GOTO ERRORHANDLER
			END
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
			WHEN 2 THEN 'Error inserting records into NextYearSalaries.'
			WHEN 3 THEN 'Error updating records in NextYearSalaries.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

GRANT EXECUTE ON [dbo].[sp_utl_Move_CYSalary_to_NYSalary_Advance] TO eeMapper
GRANT EXECUTE ON [dbo].[sp_utl_Move_CYSalary_to_NYSalary_Advance] TO eeCampus
go

