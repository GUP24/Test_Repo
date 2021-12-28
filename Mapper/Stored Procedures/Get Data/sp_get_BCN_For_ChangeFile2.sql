
-- SET ANSI_NULLS ON
-- GO
-- SET QUOTED_IDENTIFIER ON
-- GO
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [stage].[sp_get_BCN_For_ChangeFile2]

(
   @documentName varchar(50),
   @nrowCount INT OUTPUT,
   @sSPName VARCHAR(200) OUTPUT,
   @sSPMessage VARCHAR(200) OUTPUT,
   @nReturnCode INT OUTPUT,
   @nSQLCODE INT OUTPUT
)

AS

SET NOCOUNT ON


DECLARE @nTotalRowCount INT
DECLARE @sErrorMessage VARCHAR(500)
BEGIN TRY

SET @sSPName = (SELECT Name FROM SysObjects WHERE ID = @@PROCID     )


SELECT *

FROM

   mapjobsqueue

WHERE

	MAPjOBSiD = @documentName



SELECT @nTotalRowCount = @@RowCount
SET @nrowCount = @nTotalRowCount
--Do this if you want to raise an exception back to the calling application
--IF (@@nTotalRowCount=0) 
--BEGIN
--   RAISERROR('No Records' , 16, 1)          
--END
--


SET @nReturnCode=0

END TRY


BEGIN CATCH

	SET @nReturnCode=99 --OR Whatever code you want...
	
	SET @nSQLCODE = ERROR_NUMBER()

              
   -- Store the Error Message in the output var            
   SET @sErrorMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)            
    
   SET @sSPMessage =   @sErrorMessage         
     --this will raise an error back to the c# app
   --  ...if you do not want an exception raised back to the app then do not do the line below
       
   RAISERROR(@sErrorMessage, 16, 1)  
     

            
END CATCH;            
go
dba.stagetodbo
go
