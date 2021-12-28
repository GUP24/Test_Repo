CREATE PROCEDURE stage.stp_S_NextYearProductByCarrier
	@EmployersID int,
	@CarriersID int

AS

/********************************************************************************
FOR:			stp_S_NextYearProductByCarrier
DATE CREATED:	9/25/2009
AUTHOR: 		Carlis Knight
PURPOSE:		Get a list of products by carrier for an employer

DATE		MODIFIED BY	DESCRIPTION
***********************************************************************************/

SET NOCOUNT ON

SELECT	DISTINCT  p.* 
FROM	NextYearProducts p
		INNER JOIN NextYearOptions o ON o.ProductsID = p.ProductsID 
WHERE	o.CarriersID = @CarriersID
		AND p.EmployersID = @EmployersID