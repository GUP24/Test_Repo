SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonPerEmployerStartWith]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonPerEmployerStartWith]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonPerEmployerStartWith
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonPerEmployerStartWith]
(
	@intEmployersID	INT,
	@strStartWith		VARCHAR(30)
)
WITH ENCRYPTION
AS
DECLARE @strSQl VARCHAR(1000)
DECLARE @strSQl1 VARCHAR(100)
DECLARE @strSQl2 VARCHAR(1000)
DECLARE @strSQl3 VARCHAR(100)

SELECT @strSQl1 = ''

IF @strStartWith <> ''
BEGIN
	SELECT @strSQL1 = " and LastName like '" + @strStartWith + "%'  "
END



SELECT @strSQl2 = " SELECT * " +
		  " FROM persons P, " +
		  " Classes C, " +
		  " EmployersLocation L " +
		  " WHERE P.eeClassID = C.eeClassID " +
		  " AND L.EmployersLocationID = P.EmployersLocationID " +
		  " AND C.EmployersID = L.EmployersID " +
		  " AND L.EmployersID ="

SELECT @strSQl3 = " AND P.TerminationDate IS NULL order by LastName, FirstName "

SELECT @strSQl = @strSQl2 + STR(@intEmployersID) + @strSQl1 + @strSQl3

EXEC (@strSQl)
    
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonPerEmployerStartWith]  TO [eeCampus]
GO