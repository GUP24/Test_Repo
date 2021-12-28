SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_RepDespForAdmin]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_RepDespForAdmin]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_RepDespForAdmin
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_RepDespForAdmin]
(
	@intEmployersID	INT,
	@intAdminID	INT
)
WITH ENCRYPTION
AS
SELECT 	RD.*, 
	Reports.ReportFileName 
FROM 	ReportsDescAdministrator RDA,
	ReportsDescriptions RD,
	Reports
WHERE 	RDA.ReportsID = RD.ReportsID 
AND RDA.EmployersID = RD.EmployersID
AND RD.ReportsID = Reports.ReportsID 
AND RDA.AdministrationID = @intAdminID
AND RDA.EmployersID = @intEmployersID

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_RepDespForAdmin]  TO [eeCampus]
GO