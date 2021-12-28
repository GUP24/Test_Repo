create procedure stage.sp_Conversion_Standard_DataOutBAFF_Tables
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui					06/21/2004	Modified
													Added FAST_FORWARD to cursor creation

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)



/****************************************
Get the list of DataOutBAFFxxxx Tables
****************************************/
DECLARE CsrTable CURSOR FAST_FORWARD  FOR
SELECT	Name
FROM	sys.objects 
WHERE   Name like 'DataOutBAFF%'
AND		Name NOT LIKE '%BAFF11%'

DECLARE	@varConvTable	varchar(255)

SET NOCOUNT ON

OPEN CsrTable

FETCH NEXT FROM CsrTable INTO @varConvTable

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN
    	/*****************************************************
    	Call the Standard Conversion for the specified Table
    	******************************************************/
		EXEC sp_Conversion	@intEmployersID, 
							@intJobsID, 
							@varConvTable
    END

    FETCH NEXT FROM CsrTable INTO @varConvTable
END

CLOSE CsrTable
DEALLOCATE CsrTable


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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN




go
dba.stagetodbo
go
