create procedure stage.sp_br_Move_CYSalary_To_NYSalary
								(
								@intEmployersID 		as int, 
								@intJobsID				as int,
								@vcPLIC_SP_Name			as varchar(255),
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
DECLARE	@intJobsID		int

SET @intEmployersID	= 49
SET	@intJobsID = 12

EXEC	sp_br_Move_CYSalary_To_NYSalary 	
			@intEmployersID, 
			@intJobsID,
			'sp_utl_Move_CYSalary_to_NYSalary',
			'Salary1Value', 
			'Salary3Value',
			'Salary3Value',
			'Salary4Value',
			'Salary5Value',
			'Salary6Value',
			'Salary7Value',
			1,
			1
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
	

-- Inser new records into Next Year Salary table
SET @vcSQL = 
	'
	EXEC ' + @varLSPrefix + @vcPLIC_SP_Name + '
			' + CAST(@intEmployersID AS varchar) + ',
			' + @strSalary1ColName + ',
			' + @strSalary2ColName + ',
			' + @strSalary3ColName + ',
			' + @strSalary4ColName + ',
			' + @strSalary5ColName + ',
			' + @strSalary6ColName + ',
			' + @strSalary7ColName + ',
			' + CAST(@intUpdateNySalaries AS varchar) + ',
			' + CAST(@intUpdateSal1 AS varchar) + ',
			' + CAST(@intUpdateSal2 AS varchar) + ',
			' + CAST(@intUpdateSal3 AS varchar) + ',
			' + CAST(@intUpdateSal4 AS varchar) + ',
			' + CAST(@intUpdateSal5 AS varchar) + ',
			' + CAST(@intUpdateSal6 AS varchar) + ',
			' + CAST(@intUpdateSal7 AS varchar)

-- PRINT @vcSQL
EXEC(@vcSQL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error executing ' + @vcSQL
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
