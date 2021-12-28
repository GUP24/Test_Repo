create procedure stage.sp_br_Populate_BAFF_UserName_Password
	(
		@intJobsID 	as int
	)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   JobID
		
Returns :   None

Authors	:	Thuy Bui		06/30/2006

History:	

Notes:		

Sample:

exec 	sp_br_Populate_BAFF_UserName_Password	@intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


UPDATE	tn
SET		[InitialUserName]	=	L.[UserName],
		[InitialPassword]	=	L.[Password]
FROM	DataOutBAFFEmployees AS tn
		INNER JOIN PersonsCampus AS P	ON	P.[mapJobsID]	=	tn.[mapJobsID]
										AND	P.[SSN]			=	tn.[SSN]
		INNER JOIN camLogonInc AS L		ON	L.[LogonID]		=	P.[LogonID]
WHERE	tn.[mapJobsID]	=	@intJobsID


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
			WHEN 1 THEN 'Error There was a Problem Populating UserName & Password.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
