   
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_Advanced_Move_CYSalary_to_NYSalary]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_Advanced_Move_CYSalary_to_NYSalary]
GO



CREATE PROCEDURE [dbo].[map_Advanced_Move_CYSalary_to_NYSalary]
								(
								@intEmployersID 		as int, 
								@intInsertNySalaries	as int = 0,
								@intInsSalary1			as int = 1,
								@intInsSalary2			as int = 2,
								@intInsSalary3			as int = 3,
								@intInsSalary4			as int = 4,
								@intInsSalary5			as int = 5,
								@intInsSalary6			as int = 6,
								@intInsSalary7			as int = 7,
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
			Hung Bui	04/11/2003		Added EmployersID field
Notes:		

Sample:

EXEC	sp_utl_AdvancedMove_CYSalary_to_NYSalary	24,
													1,
													DEFAULT,
													DEFAULT,
													DEFAULT,
													DEFAULT,
													DEFAULT,
													DEFAULT,
													DEFAULT,
													1,
													2,
													3,
													4,
													5,
													6,
													7

*******************************************************************/

DECLARE	@intError		int
DECLARE	@intDirection	int				-- 1 == IN, 2 == OUT

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcSQL			varchar(4000)

DECLARE	@vcSET			varchar(1000)
DECLARE	@vcWHERE		varchar(1000)


/*
DECLARE	@intEmployersID 		as int, 
DECLARE @intInsertNySalaries	as int = 0,
DECLARE @intInsSalary1			as int = 1,
DECLARE @intInsSalary2			as int = 2,
DECLARE @intInsSalary3			as int = 3,
DECLARE @intInsSalary4			as int = 4,
DECLARE @intInsSalary5			as int = 5,
DECLARE @intInsSalary6			as int = 6,
DECLARE @intInsSalary7			as int = 7,
DECLARE @intUpdateSal1 			as int = 0,
DECLARE @intUpdateSal2 			as int = 0,
DECLARE @intUpdateSal3 			as int = 0,
DECLARE @intUpdateSal4 			as int = 0,
DECLARE @intUpdateSal5 			as int = 0,
DECLARE @intUpdateSal6 			as int = 0,
DECLARE @intUpdateSal7 			as int = 0

SET @intEmployersID 		= 24
SET @intInsertNySalaries	= 0
SET @intInsSalary1			= 1
SET @intInsSalary2			= 2
SET @intInsSalary3			= 3
SET @intInsSalary4			= 4
SET @intInsSalary5			= 5
SET @intInsSalary6			= 6
SET @intInsSalary7			= 7
SET @intUpdateSal1 			= 0
SET @intUpdateSal2 			= 0
SET @intUpdateSal3 			= 0
SET @intUpdateSal4 			= 0
SET @intUpdateSal5 			= 0
SET @intUpdateSal6 			= 0
SET @intUpdateSal7 			= 0

*/


IF @intInsertNySalaries = 1
	BEGIN
		-- Inser new records into Next Year Salary table
		SET @vcSQL = 
			'
			INSERT 	INTO NextYearSalaries
					(
					[PersonsID],
					[PayCycleID],
					[EmployersID],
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
					PSV.[EmployersID],
					PSV.[Salary' + CAST(@intInsSalary1 as varchar) + 'Value],
					PSV.[Salary' + CAST(@intInsSalary2 as varchar) + 'Value],
					PSV.[Salary' + CAST(@intInsSalary3 as varchar) + 'Value],
					PSV.[Salary' + CAST(@intInsSalary4 as varchar) + 'Value],
					PSV.[Salary' + CAST(@intInsSalary5 as varchar) + 'Value],
					PSV.[Salary' + CAST(@intInsSalary6 as varchar) + 'Value],
					PSV.[Salary' + CAST(@intInsSalary7 as varchar) + 'Value],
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

		--PRINT @vcSQL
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
		SET @vcSET = @vcSET + '[Salary1Value] = PSV.[Salary' + CAST(@intUpdateSal1 as varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(ISNULL(NYS.[Salary1Value],0) != ISNULL(PSV.[Salary' + CAST(@intUpdateSal1 as varchar) + 'Value],0))'
	END
	
IF @intUpdateSal2 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary2Value] = PSV.[Salary' + CAST(@intUpdateSal2 as varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(ISNULL(NYS.[Salary2Value],0) != ISNULL(PSV.[Salary' + CAST(@intUpdateSal2 as varchar) + 'Value],0))'
	END
	
IF @intUpdateSal3 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary3Value] = PSV.[Salary' + CAST(@intUpdateSal3 as varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(ISNULL(NYS.[Salary3Value],0) != ISNULL(PSV.[Salary' + CAST(@intUpdateSal3 as varchar) + 'Value],0))'
	END
	
IF @intUpdateSal4 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary4Value] = PSV.[Salary' + CAST(@intUpdateSal4 as varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(ISNULL(NYS.[Salary4Value],0) != ISNULL(PSV.[Salary' + CAST(@intUpdateSal4 as varchar) + 'Value],0))'
	END
	
IF @intUpdateSal5 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary5Value] = PSV.[Salary' + CAST(@intUpdateSal5 as varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(ISNULL(NYS.[Salary5Value],0) != ISNULL(PSV.[Salary' + CAST(@intUpdateSal5 as varchar) + 'Value],0))'
	END
	
IF @intUpdateSal6 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary6Value] = PSV.[Salary' + CAST(@intUpdateSal6 as varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(ISNULL(NYS.[Salary6Value],0) != ISNULL(PSV.[Salary' + CAST(@intUpdateSal6 as varchar) + 'Value],0))'
	END
	
IF @intUpdateSal7 > 0
	BEGIN
		SET @vcSET = @vcSET + '[Salary7Value] = PSV.[Salary' + CAST(@intUpdateSal7 as varchar) + 'Value], '

		IF @vcWHERE != ''
    		SET @vcWHERE = @vcWHERE + ' OR ' 
		SET @vcWHERE = @vcWHERE + '(ISNULL(NYS.[Salary7Value],0) != ISNULL(PSV.[Salary' + CAST(@intUpdateSal7 as varchar) + 'Value],0))'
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

		--PRINT @vcSQL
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

GRANT EXECUTE ON [dbo].[map_Advanced_Move_CYSalary_to_NYSalary] TO eeMapper
GRANT EXECUTE ON [dbo].[map_Advanced_Move_CYSalary_to_NYSalary] TO eeCampus
go

