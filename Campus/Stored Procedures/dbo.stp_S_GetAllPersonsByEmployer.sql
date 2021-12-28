CREATE PROCEDURE stage.stp_S_GetAllPersonsByEmployer  
	@EmployersID int  
  
AS  
  
SET NOCOUNT ON

SELECT	* 
FROM	Persons  
WHERE	EmployersID = @EmployersID   