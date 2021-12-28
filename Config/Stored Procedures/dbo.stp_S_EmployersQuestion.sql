/******************************************************************************************
PROCEDURE NAME:	stp_S_EmployersQuestion
AUTHOR:		Carlis Knight
DATE CREATED:	2/23/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_EmployersQuestion
	@ProductsID int,
	@CNFServerInfoID int

AS

Declare @CampDBName varchar(50)
Declare @cmd nvarchar(2000)

SET NOCOUNT ON
EXEC stp_S_CampusDatabaseName @CNFServerInfoID ,@CampDBName OUTPUT

SET @cmd = ltrim(@CampDBName) + N'.dbo.stp_S_EmployersQuestion ' + ltrim(@ProductsID)

EXEC sp_executesql @cmd