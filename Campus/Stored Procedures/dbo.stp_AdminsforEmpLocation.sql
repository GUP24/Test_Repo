SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_AdminsforEmpLocation]') 
		AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
DROP PROCEDURE [dbo].[stp_AdminsforEmpLocation]
go
CREATE PROCEDURE [dbo].[stp_AdminsforEmpLocation]

(
@EmpLocationID int,
@InterOfficeID int
)
--=============== Verified for Campus 4.5 -- Logic OK -- PK ===============================
/******************************************************************************************
PROCEDURE NAME:	stp_AdminsforEmpLocation
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	Get All the Administration for Employers Location
USED AT 	CampusXX_DA.FindAdminsforEmpLocation function
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/

WITH ENCRYPTION
AS
Select A.* from Administration A, EmpLocationAdmin Emp, EmployersLocation B 
	WHERE A.AdministrationID = Emp.AdministrationID
	AND Emp.EmployersLocationId = B.EmployersLocationId
	AND Emp.EmployersLocationID = @EmpLocationID

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_AdminsforEmpLocation]  TO [eeCampus]
GO
