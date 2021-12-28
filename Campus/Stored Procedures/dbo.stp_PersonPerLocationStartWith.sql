SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonPerLocationStartWith]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonPerLocationStartWith]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonPerLocationStartWith
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonPerLocationStartWith]
(
	@intEmpLocID	INT,
	@strStartWith	VARCHAR(30)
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

SELECT @strSQl2 = "SELECT * " +
		  " FROM persons P, " +
		  " Classes C, " +
		  " EmployersLocation E " +
		  " WHERE P.eeClassID = C.eeClassID " +
		  " AND E.EmployersLocationID = P.EmployersLocationID " +
		  " AND C.EmployersID = E.EmployersID " +
		  " AND P.EmployersLocationID = "

SELECT @strSQl3 = " AND P.TerminationDate IS NULL order by LastName, FirstName "

SELECT @strSQl = @strSQl2 + STR(@intEmpLocID) + @strSQl1 + @strSQl3

EXEC (@strSQl)
    
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonPerLocationStartWith]  TO [eeCampus]
GO