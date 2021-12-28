CREATE PROCEDURE stage.sp_sync_mapInterfaceTypes
AS
/******************************************************************
Purpose :	This Proc will add the mapInterfaceTypes table to the Mapper Command Centre interface
Inputs  :   		
Returns :   
Authors	:	Ian Kenna			Date: 23/07/2012
History:	
Notes:
*******************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName varchar(50)


BEGIN TRY
	SET @varSPName = 'sp_sync_mapInterfaceTypes'
	
	SELECT *
	FROM mapInterfaceTypes
	ORDER BY [mapInterfaceTypeDescription]
END TRY

BEGIN CATCH    
	--Get the SP Name              
	SELECT @varSPName = OBJECT_NAME(@@PROCID)                     
	-- Store the Error Message in the var                                                
	SELECT @varMessage = 'Error Number is' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is ' +         
	ERROR_MESSAGE() + ';Error At Line' + Cast(ERROR_LINE()  as varchar)          
	--This will Raise the Error with the SP Name  Error Message Set Above          
	SET @varMessage = @varSPName + '  ' + ISNULL(@varMessage,'')          
	RAISERROR(@varMessage, 16, 1)          
END CATCH

go
dba.stagetodbo
go
